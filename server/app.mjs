// Authenticated API; binds loopback by default. TLS required at reverse proxy.
import { createServer } from 'node:http';
import { timingSafeEqual } from 'node:crypto';
import { topicNames } from './explain.mjs';
import { reviewBody } from './reviews.mjs';

const tokenPattern=/^[A-Za-z0-9._~-]{32,256}$/;
function authorized(header,token) {
  if(typeof header!=='string'||!header.startsWith('Bearer ')) return false;
  const a=Buffer.from(header.slice(7)), b=Buffer.from(token);
  return a.length===b.length && timingSafeEqual(a,b);
}
function reply(res,status,body) {
  const data=JSON.stringify(body);
  res.writeHead(status,{'Content-Type':'application/json; charset=utf-8',
    'Content-Length':Buffer.byteLength(data),'Cache-Control':'no-store',
    'X-Content-Type-Options':'nosniff'});
  res.end(data);
}

export function createAuditServer({queue,token,explain=null,reviews=null,reviewToken=null,snapshots=null}) {
  if(!tokenPattern.test(token??'')) throw new Error('Configure a 32–256 character random bearer token');
  if(reviews && (!tokenPattern.test(reviewToken??'')||reviewToken===token))
    throw new Error('Configure a separate review-only token');
  const explaining=new Set();
  const explanations=new Map();
  const server=createServer({requestTimeout:120000,headersTimeout:10000,maxHeaderSize:8192},async(req,res)=>{
    try {
      const url=new URL(req.url,'http://localhost');
      const owner=authorized(req.headers.authorization,token);
      const review=/^\/v1\/reviews\/([a-f0-9]{64})$/.exec(url.pathname);
      const reviewer=reviews&&authorized(req.headers.authorization,reviewToken);
      if(!owner&&!(review&&reviewer)) {
        req.resume(); reply(res,401,{error:'Unauthorized'}); return;
      }
      const snapshot=/^\/v1\/snapshots\/([a-f0-9]{64})$/.exec(url.pathname);
      if(snapshot&&owner){
        if(!snapshots){req.resume();reply(res,503,{error:'Snapshot storage not configured'});return;}
        const hash=snapshot[1];
        if(req.method==='PUT'){reply(res,201,await snapshots.put(hash,req));return;}
        if(req.method==='GET'){req.resume();await snapshots.get(hash,res);return;}
        if(req.method==='DELETE'){req.resume();reply(res,200,await snapshots.remove(hash));return;}
        req.resume();reply(res,405,{error:'Method not allowed'});return;
      }
      if(review) {
        if(!reviews){req.resume();reply(res,503,{error:'Review store not configured'});return;}
        const hash=review[1];
        if(req.method==='GET'){req.resume();reply(res,200,{notes:await reviews.list(hash)});return;}
        if(req.method==='POST'){reply(res,201,{note:await reviews.add(hash,await reviewBody(req))});return;}
        if(req.method==='DELETE'&&owner){req.resume();reply(res,200,await reviews.removeProject(hash));return;}
        req.resume();reply(res,405,{error:'Method not allowed'});return;
      }
      if(req.method==='GET' && url.pathname==='/v1/health') {
        reply(res,200,{status:'ok',audit:true,explain:!!explain,explainTopics:explain?topicNames:[],maxBytes:queue.maxBytes,reviews:!!reviews,snapshots:!!snapshots}); return;
      }
      if(req.method==='POST' && url.pathname==='/v1/jobs') {
        if(req.headers['content-type']!=='application/vnd.android.package-archive') {
          req.resume(); reply(res,415,{error:'Expected APK content type'}); return;
        }
        if(req.headers['transfer-encoding']||!/^\d+$/.test(req.headers['content-length']??'')) {
          req.resume(); reply(res,411,{error:'Content-Length required'}); return;
        }
        const job=await queue.accept(req,Number(req.headers['content-length']));
        reply(res,202,job); return;
      }
      const match=/^\/v1\/jobs\/([a-f0-9-]{36})(\/explain(?:\/([a-z-]+))?)?$/.exec(url.pathname);
      if(!match) { req.resume(); reply(res,404,{error:'Not found'}); return; }
      const [,id,action,requestedTopic]=match;
      const topic=requestedTopic??'overview';
      const cacheKey=id+'|'+topic;
      if(action&&!topicNames.includes(topic)){req.resume();reply(res,400,{error:'Unsupported explanation topic'});return;}
      await queue.sweep();
      for(const key of explanations.keys()) if(!queue.get(key.split('|')[0])) explanations.delete(key);
      const job=queue.get(id);
      if(!job) { reply(res,404,{error:'Job not found'}); return; }
      if(req.method==='GET'&&!action) { reply(res,200,job); return; }
      if(req.method==='DELETE'&&!action) {
        await queue.remove(id); for(const key of explanations.keys())if(key.startsWith(id+'|'))explanations.delete(key); reply(res,200,{deleted:true}); return;
      }
      if(req.method==='POST'&&action) {
        // Explicit action, no arbitrary prompt or source input.
        if(Number(req.headers['content-length']??0)!==0||req.headers['transfer-encoding']) {
          req.resume(); reply(res,400,{error:'No request body accepted'}); return;
        }
        if(!explain) { reply(res,503,{error:'AI provider not configured'}); return; }
        if(job.status!=='complete') { reply(res,409,{error:'Audit not complete'}); return; }
        if(explanations.has(cacheKey)) { reply(res,200,{explanation:explanations.get(cacheKey),topic}); return; }
        if(explaining.size>=1) { reply(res,429,{error:'Explanation in progress'}); return; }
        explaining.add(cacheKey);
        try {
          const output=await explain(job.result,topic);
          if(queue.get(id)) explanations.set(cacheKey,output);
          reply(res,200,{explanation:output,topic});
        } finally { explaining.delete(cacheKey); }
        return;
      }
      req.resume(); reply(res,405,{error:'Method not allowed'});
    } catch(e) {
      req.resume();
      if(!res.headersSent&&!res.destroyed) reply(res,e.status??500,{error:e.status?e.message:'Request failed'});
    }
  });
  return server;
}
