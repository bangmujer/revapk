// Start with Node 22+, Flutter/Dart dependencies installed and a private token.
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { AuditQueue } from './queue.mjs';
import { createAuditServer } from './app.mjs';
import { modelExplainer } from './explain.mjs';
import { ReviewStore } from './reviews.mjs';
import { SnapshotStore } from './snapshots.mjs';
import { executable, invoke } from '../companion/process.mjs';

const repo=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const dart=await executable(process.env.REVAPK_DART,'REVAPK_DART');
const root=await mkdtemp(join(tmpdir(),'revapk-worker-'));
const maxBytes=64*1024*1024;
const audit=async path=>{
  // Do not pass server authentication/provider keys to the analysis subprocess.
  const env={PATH:process.env.PATH??'',HOME:process.env.HOME??root};
  const result=await invoke(dart,['run',join(repo,'tool/revapk.dart'),'scan',path],
    {cwd:repo,env,timeout:180_000,maxOutput:4*1024*1024});
  return JSON.parse(result.stdout);
};
const queue=new AuditQueue({root,audit,maxBytes});
const explain=modelExplainer({endpoint:process.env.REVAPK_AI_ENDPOINT,
  model:process.env.REVAPK_AI_MODEL,key:process.env.REVAPK_AI_KEY});
const reviews=process.env.REVAPK_REVIEW_DIR?new ReviewStore(resolve(process.env.REVAPK_REVIEW_DIR)):null;
const snapshots=process.env.REVAPK_SNAPSHOT_DIR?new SnapshotStore(resolve(process.env.REVAPK_SNAPSHOT_DIR)):null;
const server=createAuditServer({queue,token:process.env.REVAPK_TOKEN,explain,reviews,reviewToken:process.env.REVAPK_REVIEW_TOKEN,snapshots});
const port=Number(process.env.REVAPK_PORT??8787);
if(!Number.isInteger(port)||port<1024||port>65535) throw new Error('Invalid port');
server.listen(port,'127.0.0.1',()=>console.log(`RevAPK worker listening on loopback:${port}`));
const sweep=setInterval(()=>void queue.sweep().catch(()=>{}),60000); sweep.unref();
for(const signal of ['SIGTERM','SIGINT']) {
  process.once(signal,()=>{clearInterval(sweep);server.close(async()=>{
    // Running worker is bounded by timeout. Avoid deleting a live job directory.
    while(queue.running) await new Promise(r=>setTimeout(r,200));
    await rm(root,{recursive:true,force:true});process.exit(0);
  });});
}
