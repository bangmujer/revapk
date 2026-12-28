import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp,readFile,writeFile,rm } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { smokeTest } from '../smoke.mjs';

const fixtures=await readFile(new URL('../../test/core/audit_fixtures.dart',import.meta.url),'utf8');
const data=Buffer.from(/const apkFixture = '([^']+)'/.exec(fixtures)[1],'base64');
const opts={adb:process.execPath,aapt:process.execPath,apksigner:process.execPath,
  serial:'emulator-5554',packageName:'com.example.fixture',activity:'.MainActivity',confirmed:true};

test('smoke checks verified debug APK, empty emulator, and removes only test install',async()=>{
  const root=await mkdtemp(join(tmpdir(),'revapk-smoke-'));
  const path=join(root,'test.apk'); await writeFile(path,data);
  try {
    const calls=[];
    const runner=async(_,args)=>{
      calls.push(args);
      let stdout='';
      if(args[0]==='dump') stdout="package: name='com.example.fixture'\napplication-debuggable\n";
      if(args.includes('ro.kernel.qemu')) stdout='1\n';
      if(args.includes('install')||args.includes('uninstall')) stdout='Success\n';
      if(args.includes('start')) stdout='Status: ok\n';
      if(args.includes('pidof')) stdout='1234\n';
      if(args.includes('jdwp')) stdout='1234\n';
      if(args.includes('logcat')) stdout='I/Test(1234): private-message\nE/Test(1234): crash detail\n';
      return {stdout,stderr:''};
    };
    const result=await smokeTest(path,{...opts,run:runner});
    assert.equal(result.cleanedUp,true);
    assert.equal(result.processObserved,true);
    assert.deepEqual(calls.at(-1),['-s','emulator-5554','uninstall','com.example.fixture']);
    assert.ok(calls.every(args=>!args.includes('-r')&&!args.includes('-d')));
    const observed=await smokeTest(path,{...opts,observeSeconds:2,sleep:async()=>{},run:runner});
    assert.equal(observed.timeline.length,3);
    assert.equal(observed.debugTransportObserved,true);
    assert.equal(observed.logLevelCounts.E,1);
    assert.ok(!JSON.stringify(observed).includes('private-message'));
    await assert.rejects(smokeTest(path,{...opts,observeSeconds:61,run:runner}),/duration/);
    await assert.rejects(smokeTest(path,{...opts,serial:'physical-device',run:runner}),/emulator/);
    let installed=false;
    const occupied=async(cmd,args)=>{
      if(args.includes('list')) return {stdout:'package:com.example.fixture\n'};
      if(args.includes('install')) installed=true;
      return runner(cmd,args);
    };
    await assert.rejects(smokeTest(path,{...opts,run:occupied}),/already installed/);
    assert.equal(installed,false);
    const broken=async(cmd,args)=>{
      if(args.includes('start')) return {stdout:'Error: launch failed\n'};
      return runner(cmd,args);
    };
    await assert.rejects(smokeTest(path,{...opts,run:broken}),/Launch not confirmed/);
    assert.equal(calls.at(-1)[2],'uninstall');
  } finally { await rm(root,{recursive:true,force:true}); }
});
