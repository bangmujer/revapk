import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp,rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { once } from 'node:events';
import { ReviewStore } from '../../server/reviews.mjs';
import { createAuditServer } from '../../server/app.mjs';

test('review-only token cannot access audit, notes persist, concurrent append, owner delete',async()=>{
  const root=await mkdtemp(join(tmpdir(),'revapk-review-'));
  const owner='o'.repeat(40),reviewer='r'.repeat(40),hash='a'.repeat(64);
  const store=new ReviewStore(root);
  const queue={maxBytes:100};
  const server=createAuditServer({queue,token:owner,reviews:store,reviewToken:reviewer});
  server.listen(0,'127.0.0.1');await once(server,'listening');
  const base='http://127.0.0.1:'+server.address().port;
  const headers={Authorization:'Bearer '+reviewer};
  const path='/v1/reviews/'+hash;
  try{
    assert.equal((await fetch(base+'/v1/health',{headers})).status,401);
    assert.equal((await fetch(base+path)).status,401);
    const responses=await Promise.all(['One','Two'].map(text=>fetch(base+path,{method:'POST',
      headers:{...headers,'Content-Type':'application/json'},body:JSON.stringify({author:'Tester',text})})));
    assert.ok(responses.every(r=>r.status===201));
    assert.equal((await new ReviewStore(root).list(hash)).length,2);
    assert.equal((await fetch(base+path,{headers})).status,200);
    assert.equal((await fetch(base+path,{method:'DELETE',headers})).status,405);
    assert.equal((await fetch(base+path,{method:'DELETE',headers:{Authorization:'Bearer '+owner}})).status,200);
    assert.deepEqual(await store.list(hash),[]);
  }finally{server.close();await once(server,'close');await rm(root,{recursive:true,force:true});}
});
