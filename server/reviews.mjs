// Private single-team review notes: no APK/source upload, no public links.
import { randomUUID } from 'node:crypto';
import { mkdir, mkdtemp, readFile, rename, rm, stat, writeFile } from 'node:fs/promises';
import { join } from 'node:path';

export const reviewHash=/^[a-f0-9]{64}$/;
const maxNotes=1000, maxPerProject=100, maxStore=4*1024*1024;
const fail=(status,message)=>Object.assign(new Error(message),{status});
function validateNote(value) {
  if(!value||typeof value!=='object'||Array.isArray(value)||
      Object.keys(value).sort().join(',')!=='author,text'||
      typeof value.author!=='string'||typeof value.text!=='string')
    throw fail(400,'Expected author and text');
  const author=value.author.trim(),text=value.text.trim();
  if(!author||author.length>60||!text||text.length>1000||
      /[\u0000-\u0008\u000b-\u001f\u007f]/.test(author+text))
    throw fail(400,'Review note length or characters invalid');
  return {author,text};
}

export class ReviewStore {
  constructor(root) {this.root=root;this.file=join(root,'reviews.json');this.tail=Promise.resolve();}
  async _read() {
    await mkdir(this.root,{recursive:true,mode:0o700});
    try{
      if((await stat(this.file)).size>maxStore)throw new Error('Review store exceeds cap');
      const data=JSON.parse(await readFile(this.file,'utf8'));
      if(data.version!==1||!Array.isArray(data.notes)||data.notes.length>maxNotes)
        throw new Error('Review store invalid');
      return data.notes;
    }catch(e){if(e.code==='ENOENT')return [];throw e;}
  }
  async list(hash) {
    if(!reviewHash.test(hash))throw fail(400,'Invalid project hash');
    await this.tail;
    return (await this._read()).filter(note=>note.sha256===hash);
  }
  _serialize(task) {
    const pending=this.tail.then(task);
    this.tail=pending.catch(()=>{});
    return pending;
  }
  async _write(notes) {
    const text=JSON.stringify({version:1,notes});
    if(Buffer.byteLength(text)>maxStore)throw fail(507,'Review storage full');
    const temp=await mkdtemp(join(this.root,'.review-'));
    try{
      const dest=join(temp,'reviews.json');
      await writeFile(dest,text,{flag:'wx',mode:0o600});
      await rename(dest,this.file);
    }finally{await rm(temp,{recursive:true,force:true});}
  }
  add(hash,value) {
    if(!reviewHash.test(hash))throw fail(400,'Invalid project hash');
    const {author,text}=validateNote(value);
    return this._serialize(async()=>{
      const notes=await this._read();
      if(notes.length>=maxNotes||notes.filter(n=>n.sha256===hash).length>=maxPerProject)
        throw fail(507,'Review storage full');
      const note={id:randomUUID(),sha256:hash,author,text,createdAt:new Date().toISOString()};
      await this._write([...notes,note]);
      return note;
    });
  }
  removeProject(hash) {
    if(!reviewHash.test(hash))throw fail(400,'Invalid project hash');
    return this._serialize(async()=>{
      const notes=await this._read();
      await this._write(notes.filter(n=>n.sha256!==hash));
      return {deleted:true};
    });
  }
}

export async function reviewBody(req) {
  if(req.headers['content-type']!=='application/json'||
      req.headers['transfer-encoding']||!/^\d+$/.test(req.headers['content-length']??''))
    throw fail(400,'Expected JSON with Content-Length');
  const length=Number(req.headers['content-length']);
  if(length<2||length>8192)throw fail(413,'Note payload too large');
  const chunks=[];let total=0;
  for await(const chunk of req){
    total+=chunk.length;if(total>8192)throw fail(413,'Note payload too large');
    chunks.push(chunk);
  }
  if(total!==length)throw fail(400,'Mismatched note length');
  try{return JSON.parse(Buffer.concat(chunks).toString('utf8'));}
  catch{throw fail(400,'Invalid note JSON');}
}
