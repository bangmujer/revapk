// Synthetic APK, injected tool runner, real HTTP queue and provider contracts.
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, readFile, copyFile, rm } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { once } from 'node:events';
import { validateApk } from '../zip-guard.mjs';
import { Toolchain } from '../workspace.mjs';
import { AuditQueue } from '../../server/queue.mjs';
import { createAuditServer } from '../../server/app.mjs';
import { modelExplainer,safeSummary } from '../../server/explain.mjs';

const fixtureText=await readFile(new URL('../../test/core/audit_fixtures.dart',import.meta.url),'utf8');
const fixture=name=>Buffer.from(new RegExp(`const ${name} = '([^']+)'`).exec(fixtureText)[1],'base64');
const sample=fixture('apkFixture');
const hash='a'.repeat(64);
const token='test-token-012345678901234567890123456789';
const delay=()=>new Promise(resolve=>setTimeout(resolve,20));

test('ZIP guard valid fixture and traversal rejection',async()=>{
  const root=await mkdtemp(join(tmpdir(),'revapk-zip-'));
  try {
    const apk=join(root,'sample.apk');
    await writeFile(apk,sample);
    assert.equal((await validateApk(apk)).entries,4);
    await writeFile(apk,fixture('traversalFixture'));
    await assert.rejects(validateApk(apk),/Unsafe ZIP path/);
  } finally {await rm(root,{recursive:true,force:true});}
});

test('decode, rebuild, sign, verify stages with mock tools, no overwrite or key in argv',async()=>{
  const root=await mkdtemp(join(tmpdir(),'revapk-pipeline-'));
  try {
    const apk=join(root,'sample.apk'),project=join(root,'project'),out=join(root,'new.apk'),keystore=join(root,'key');
    await writeFile(apk,sample);await writeFile(keystore,'synthetic');
    const calls=[];
    const runner=async(_,args,opts)=>{
      calls.push(args);
      if(args[0]==='d') {
        const dir=args[args.indexOf('-o')+1];await mkdir(dir);
        await writeFile(join(dir,'AndroidManifest.xml'),'<manifest/>');
      } else if(args[0]==='-d') {await mkdir(args[1]);}
      else if(args[0]==='b') await writeFile(args[args.indexOf('-o')+1],sample);
      else if(args[0]==='-f') await copyFile(args[2],args[3]);
      else if(args[0]==='sign') {
        assert.equal(opts.env.REVAPK_KS_PASS,'fictional');
        assert.ok(!args.includes('fictional'));
        const target=args[args.indexOf('--out')+1];
        await copyFile(args.at(-1),target);
        if(args[args.indexOf('--v4-signing-enabled')+1]==='true')
          await writeFile(target+'.idsig','synthetic-v4');
      } else if(args[0]==='verify' && args.includes('--v4-signature-file')) {
        assert.equal(await readFile(args[args.indexOf('--v4-signature-file')+1],'utf8'),'synthetic-v4');
        return {stdout:'Verified using v4 scheme (APK Signature Scheme v4): true',stderr:''};
      }
      return {stdout:'mock certificate verification',stderr:''};
    };
    const tool=process.execPath;
    const t=new Toolchain({apktool:tool,jadx:tool,zipalign:tool,apksigner:tool,run:runner});
    assert.equal((await t.decode(apk,project,{java:true})).java,true);
    const result=await t.rebuild(project,out,{keystore,alias:'test',env:{REVAPK_KS_PASS:'fictional'}});
    assert.equal(result.signatureVerified,true);
    assert.equal(result.runtimeTested,false);
    assert.deepEqual(await readFile(apk),sample);
    assert.deepEqual(calls.map(args=>args[0]),['d','-d','b','-f','sign','verify']);
    await assert.rejects(t.rebuild(project,out,{keystore,alias:'test'}),/already exists/);
    assert.equal((await t.verify(out)).signatureVerified,true);
    const v4out=join(root,'v4.apk');
    const v4=await t.rebuild(project,v4out,{keystore,alias:'test',v4:true,env:{REVAPK_KS_PASS:'fictional'}});
    assert.equal(v4.v4Verified,true);
    assert.equal((await t.verify(v4out,{v4:true})).v4Verified,true);
    const signout=join(root,'signed.apk');
    assert.equal((await t.sign(apk,signout,{keystore,alias:'test',v4:true,env:{REVAPK_KS_PASS:'fictional'}})).v4Verified,true);
    const collision=join(root,'collision.apk');
    await writeFile(collision+'.idsig','do not overwrite');
    await assert.rejects(t.sign(apk,collision,{keystore,alias:'test',v4:true,env:{REVAPK_KS_PASS:'fictional'}}),/already exists/);
    await rm(v4out+'.idsig');
    await assert.rejects(t.verify(v4out,{v4:true}),/ENOENT/);
  }finally{await rm(root,{recursive:true,force:true});}
});

test('authenticated HTTP worker queue, artifact deletion, explanation and job delete',async()=>{
  const root=await mkdtemp(join(tmpdir(),'revapk-http-'));
  let auditCalls=0,explainCalls=0;
  const queue=new AuditQueue({root,maxJobs:2,audit:async path=>{
    assert.deepEqual(await readFile(path),sample);auditCalls++;return {sha256:hash,entryCount:4};
  }});
  const server=createAuditServer({queue,token,explain:async(_report,topic)=>{explainCalls++;return topic==='overview'?'Review defensive settings':'Topic: '+topic;}});
  server.listen(0,'127.0.0.1');await once(server,'listening');
  const base=`http://127.0.0.1:${server.address().port}`,headers={Authorization:`Bearer ${token}`};
  try{
    assert.equal((await fetch(base+'/v1/health')).status,401);
    const health=await fetch(base+'/v1/health',{headers});
    assert.equal(health.status,200);
    assert.ok((await health.json()).explainTopics.includes('compatibility'));
    const res=await fetch(base+'/v1/jobs',{method:'POST',headers:{...headers,'Content-Type':'application/vnd.android.package-archive'},body:sample});
    assert.equal(res.status,202);
    const job=await res.json();
    let record;
    for(let i=0;i<50;i++){
      record=await (await fetch(base+'/v1/jobs/'+job.id,{headers})).json();
      if(record.status==='complete')break;await delay();
    }
    assert.equal(record.status,'complete');assert.equal(record.result.sha256,hash);
    assert.equal(auditCalls,1);
    for(let i=0;i<2;i++){
      const r=await fetch(base+'/v1/jobs/'+job.id+'/explain',{method:'POST',headers,body:''});
      assert.equal(r.status,200);assert.equal((await r.json()).explanation,'Review defensive settings');
    }
    assert.equal(explainCalls,1);
    for(let i=0;i<2;i++){
      const topic=await fetch(base+'/v1/jobs/'+job.id+'/explain/compatibility',{method:'POST',headers,body:''});
      assert.equal(topic.status,200);
      assert.equal((await topic.json()).explanation,'Topic: compatibility');
    }
    assert.equal(explainCalls,2);
    const invalid=await fetch(base+'/v1/jobs/'+job.id+'/explain/arbitrary',{method:'POST',headers,body:''});
    assert.equal(invalid.status,400);
    assert.equal(explainCalls,2);
    const del=await fetch(base+'/v1/jobs/'+job.id,{method:'DELETE',headers});
    assert.equal(del.status,200);
    assert.equal((await fetch(base+'/v1/jobs/'+job.id,{headers})).status,404);
  }finally{server.close();await once(server,'close');await rm(root,{recursive:true,force:true});}
});

test('AI payload excludes filename, package, raw evidence and credentials',async()=>{
  const report={file:'private.apk',sha256:hash,manifest:{package:'sensitive.example',permissions:['PRIVATE']},
    protectionLayers:[{name:'SSL pinning',score:60,evidence:['secret-test-value']}],frameworks:['Flutter','private'],extended:{dexStructure:{'private-dex':{classes:['Lprivate;'],methodIdReferences:{'Lprivate;':['secretMethod']},publicApiCategories:{Crypto:2,private:99}}}}};
  const summary=JSON.stringify(safeSummary(report));
  for(const secret of ['private.apk','sensitive.example','PRIVATE','secret-test-value',hash,'private-dex','Lprivate;','secretMethod']) assert.ok(!summary.includes(secret));
  assert.equal(safeSummary(report).publicApiCategoryCounts.Crypto,2);
  assert.equal(safeSummary(report).dexClassCount,1);
  const fn=modelExplainer({endpoint:'https://example.invalid/chat',model:'fixture-model',key:'provider-key',
    fetchImpl:async(_,options)=>{
      assert.ok(!options.body.includes('private.apk'));assert.ok(!options.body.includes('provider-key'));
      return new Response(JSON.stringify({choices:[{message:{content:'Test explanation'}}]}));
    }});
  assert.equal(await fn(report),'Test explanation');
  assert.equal(await fn(report,'validation'),'Test explanation');
  await assert.rejects(fn(report,'arbitrary'),/Unsupported/);
});
