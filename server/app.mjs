// Authenticated API; binds loopback by default. TLS required at reverse proxy.
import { createServer } from 'node:http';
import { timingSafeEqual } from 'node:crypto';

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

export function createAuditServer({queue,token,explain=null}) {
  if(!tokenPattern.test(token??'')) throw new Error('Configure a 32–256 character random bearer token');
  const explaining=new Set();
  const explanations=new Map();
  const server=createServer({requestTimeout:120000,headersTimeout:10000,maxHeaderSize:8192},async(req,res)=>{
    if(!authorized(req.headers.authorization,token)) {
      req.resume(); reply(res,401,{error:'Unauthorized'}); return;
    }
    try {
      const url=new URL(req.url,'http://localhost');
      if(req.method==='GET' && url.pathname==='/v1/health') {
        reply(res,200,{status:'ok',audit:true,explain:!!explain,maxBytes:queue.maxBytes}); return;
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
      const match=/^\/v1\/jobs\/([a-f0-9-]{36})(\/explain)?$/.exec(url.pathname);
      if(!match) { req.resume(); reply(res,404,{error:'Not found'}); return; }
      const [,id,action]=match;
      await queue.sweep();
      for(const key of explanations.keys()) if(!queue.get(key)) explanations.delete(key);
      const job=queue.get(id);
      if(!job) { reply(res,404,{error:'Job not found'}); return; }
      if(req.method==='GET'&&!action) { reply(res,200,job); return; }
      if(req.method==='DELETE'&&!action) {
        await queue.remove(id); explanations.delete(id); reply(res,200,{deleted:true}); return;
      }
      if(req.method==='POST'&&action) {
        // Explicit action, no arbitrary prompt or source input.
        if(Number(req.headers['content-length']??0)!==0||req.headers['transfer-encoding']) {
          req.resume(); reply(res,400,{error:'No request body accepted'}); return;
        }
        if(!explain) { reply(res,503,{error:'AI provider not configured'}); return; }
        if(job.status!=='complete') { reply(res,409,{error:'Audit not complete'}); return; }
        if(explanations.has(id)) { reply(res,200,{explanation:explanations.get(id)}); return; }
        if(explaining.size>=1) { reply(res,429,{error:'Explanation in progress'}); return; }
        explaining.add(id);
        try {
          const output=await explain(job.result);
          if(queue.get(id)) explanations.set(id,output);
          reply(res,200,{explanation:output});
        } finally { explaining.delete(id); }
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
