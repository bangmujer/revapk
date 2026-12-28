// Owner-only immutable encrypted snapshot storage; server never receives the encryption key.
import { createHash } from 'node:crypto';
import { createReadStream, createWriteStream } from 'node:fs';
import { mkdir,mkdtemp,link,rm,readdir,stat } from 'node:fs/promises';
import { join } from 'node:path';
import { pipeline } from 'node:stream/promises';
import { Transform } from 'node:stream';
export const snapshotHash=/^[a-f0-9]{64}$/;
export const snapshotMax=32*1024*1024+128;
const fail=(status,message)=>Object.assign(new Error(message),{status});
export class SnapshotStore {
  constructor(root){this.root=root;this.busy=false;}
  path(hash){if(!snapshotHash.test(hash))throw fail(400,'Invalid snapshot hash');return join(this.root,hash+'.rvs');}
  async put(hash,req){
    if(req.headers['content-type']!=='application/octet-stream'||req.headers['transfer-encoding']||
       !/^\d+$/.test(req.headers['content-length']??''))throw fail(400,'Expected bounded encrypted body');
    const length=Number(req.headers['content-length']);
    if(length<64||length>snapshotMax)throw fail(413,'Snapshot size limit');
    if(this.busy)throw fail(429,'Snapshot upload already running');
    this.busy=true;
    let temp;
    try{
      await mkdir(this.root,{recursive:true,mode:0o700});
      const target=this.path(hash);
      const existing=await stat(target).catch(e=>e.code==='ENOENT'?null:Promise.reject(e));
      if(existing){req.resume();throw fail(409,'Snapshot already exists');}
      if((await readdir(this.root)).filter(n=>/^[a-f0-9]{64}\.rvs$/.test(n)).length>=8)
        throw fail(507,'Snapshot storage full');
      temp=await mkdtemp(join(this.root,'.incoming-'));
      const file=join(temp,'data');
      const digest=createHash('sha256');let total=0;
      await pipeline(req,new Transform({transform(chunk,_encoding,done){
        total+=chunk.length;
        if(total>length||total>snapshotMax){done(fail(413,'Snapshot size mismatch'));return;}
        digest.update(chunk);done(null,chunk);
      }}),createWriteStream(file,{flags:'wx',mode:0o600}));
      if(total!==length||digest.digest('hex')!==hash)throw fail(400,'Snapshot digest mismatch');
      await link(file,target);
      return {sha256:hash,size:total};
    }finally{if(temp)await rm(temp,{recursive:true,force:true});this.busy=false;}
  }
  async get(hash,res){
    const path=this.path(hash);
    const info=await stat(path).catch(e=>e.code==='ENOENT'?null:Promise.reject(e));
    if(!info||!info.isFile()||info.size>snapshotMax)throw fail(404,'Snapshot not found');
    res.writeHead(200,{'Content-Type':'application/octet-stream','Content-Length':info.size,
      'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});
    await pipeline(createReadStream(path),res);
  }
  async remove(hash){
    if(this.busy)throw fail(429,'Snapshot upload running');
    await rm(this.path(hash),{force:true});return {deleted:true};
  }
}
