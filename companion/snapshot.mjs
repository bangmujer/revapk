// Explicit encrypted project archive sync. Raw project bytes and encryption key never leave client.
import { createCipheriv,createDecipheriv,createHash,randomBytes,scryptSync } from 'node:crypto';
import { readFile,writeFile,stat } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';
const magic=Buffer.from('REVAPK-SNAPSHOT-1\0');
const maxPlain=32*1024*1024, maxEncrypted=maxPlain+128;
const hashOf=data=>createHash('sha256').update(data).digest('hex');
function keyOf(secret,salt){
  if(typeof secret!=='string'||secret.length<24||secret.length>512)
    throw Error('Set a strong separate REVAPK_SNAPSHOT_KEY (24+ characters)');
  return scryptSync(secret,salt,32,{N:32768,r:8,p:1,maxmem:64*1024*1024});
}
export function encryptSnapshot(data,secret){
  if(data.length<4||data.length>maxPlain||data[0]!==0x50||data[1]!==0x4b)
    throw Error('Select a portable project ZIP up to 32 MiB');
  const salt=randomBytes(16),iv=randomBytes(12),key=keyOf(secret,salt);
  try{
    const header=Buffer.concat([magic,salt,iv]);
    const cipher=createCipheriv('aes-256-gcm',key,iv);cipher.setAAD(header);
    const encrypted=Buffer.concat([cipher.update(data),cipher.final()]);
    return Buffer.concat([header,cipher.getAuthTag(),encrypted]);
  }finally{key.fill(0);}
}
export function decryptSnapshot(blob,secret){
  const headerLength=magic.length+28;
  if(blob.length<headerLength+20||blob.length>maxEncrypted||!blob.subarray(0,magic.length).equals(magic))
    throw Error('Invalid encrypted snapshot envelope');
  const salt=blob.subarray(magic.length,magic.length+16),iv=blob.subarray(magic.length+16,headerLength);
  const key=keyOf(secret,salt);
  try{
    const d=createDecipheriv('aes-256-gcm',key,iv);
    d.setAAD(blob.subarray(0,headerLength));d.setAuthTag(blob.subarray(headerLength,headerLength+16));
    return Buffer.concat([d.update(blob.subarray(headerLength+16)),d.final()]);
  }finally{key.fill(0);}
}
export function syncClient({base,token,secret,fetchImpl=fetch,allowTestHttp=false}){
  const url=new URL(base);
  if((url.protocol!=='https:'&&!(allowTestHttp&&url.protocol==='http:'&&url.hostname==='127.0.0.1'))||
     url.username||url.password||url.search||url.hash)throw Error('Use a private HTTPS worker URL');
  if(!/^[A-Za-z0-9._~-]{32,256}$/.test(token??''))throw Error('Owner token required');
  const request=async(hash,method,body)=>{
    if(!/^[a-f0-9]{64}$/.test(hash))throw Error('Invalid snapshot hash');
    const res=await fetchImpl(url.href.replace(/\/+$/,'')+'/v1/snapshots/'+hash,{
      method,headers:{Authorization:'Bearer '+token,...(body?{'Content-Type':'application/octet-stream'}:{})},
      body,redirect:'error',signal:AbortSignal.timeout(120000)});
    if(!res.ok)throw Error('Snapshot worker HTTP '+res.status);
    return res;
  };
  return {
    async push(data){
      const blob=encryptSnapshot(data,secret),hash=hashOf(blob);
      await request(hash,'PUT',blob);return {sha256:hash,size:blob.length};
    },
    async pull(hash){
      const response=await request(hash,'GET');
      const declared=Number(response.headers.get('content-length'));
      if(!Number.isInteger(declared)||declared<64||declared>maxEncrypted)throw Error('Invalid snapshot length');
      const chunks=[];let total=0;
      for await(const chunk of response.body){total+=chunk.length;if(total>declared)throw Error('Snapshot size mismatch');chunks.push(Buffer.from(chunk));}
      const data=Buffer.concat(chunks);
      if(total!==declared||hashOf(data)!==hash)throw Error('Snapshot digest mismatch');
      return decryptSnapshot(data,secret);
    },
    async remove(hash){await request(hash,'DELETE');return {deleted:true,sha256:hash};}
  };
}
async function main(){
  const [command,first,second]=process.argv.slice(2);
  const client=syncClient({base:process.env.REVAPK_SNAPSHOT_URL,token:process.env.REVAPK_TOKEN,
    secret:process.env.REVAPK_SNAPSHOT_KEY});
  if(command==='push'&&first&&!second){
    if((await stat(first)).size>maxPlain)throw Error('Project archive exceeds 32 MiB');
    return client.push(await readFile(first));
  }
  if(command==='pull'&&first&&second){
    const plain=await client.pull(first);
    await writeFile(second,plain,{flag:'wx',mode:0o600});return {output:second,sha256:hashOf(plain)};
  }
  if(command==='delete'&&first&&!second)return client.remove(first);
  throw Error('Usage: snapshot.mjs push project.zip | pull encrypted-sha256 new.zip | delete encrypted-sha256');
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href){
  try{console.log(JSON.stringify(await main(),null,2));}
  catch(e){console.error('RevAPK snapshot:',e.message);process.exitCode=1;}
}
