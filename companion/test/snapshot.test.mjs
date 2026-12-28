import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp,rm,readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { once } from 'node:events';
import { SnapshotStore } from '../../server/snapshots.mjs';
import { createAuditServer } from '../../server/app.mjs';
import { encryptSnapshot,decryptSnapshot,syncClient } from '../snapshot.mjs';
const secret='synthetic-test-key-strong-long-only';
const source=Buffer.from('PK\x03\x04synthetic private project bytes');
test('AES-GCM snapshot rejects wrong key and tampered ciphertext',()=>{
  const encrypted=encryptSnapshot(source,secret);
  assert.ok(!encrypted.includes(source));
  assert.deepEqual(decryptSnapshot(encrypted,secret),source);
  assert.throws(()=>decryptSnapshot(encrypted,secret+'wrong'));
  encrypted[encrypted.length-1]^=1;
  assert.throws(()=>decryptSnapshot(encrypted,secret));
});
test('owner-only encrypted snapshot HTTP push/pull/delete',async()=>{
  const root=await mkdtemp(join(tmpdir(),'revapk-snapshot-'));
  const token='t'.repeat(40);
  const server=createAuditServer({queue:{maxBytes:1},token,snapshots:new SnapshotStore(root)});
  server.listen(0,'127.0.0.1');await once(server,'listening');
  const base='http://127.0.0.1:'+server.address().port;
  try{
    const client=syncClient({base,token,secret,allowTestHttp:true});
    const pushed=await client.push(source);
    assert.ok(!(await readFile(join(root,pushed.sha256+'.rvs'))).includes(source));
    assert.equal((await fetch(base+'/v1/snapshots/'+pushed.sha256)).status,401);
    assert.deepEqual(await client.pull(pushed.sha256),source);
    await client.remove(pushed.sha256);
    await assert.rejects(client.pull(pushed.sha256),/404/);
  }finally{server.close();await once(server,'close');await rm(root,{recursive:true,force:true});}
});
