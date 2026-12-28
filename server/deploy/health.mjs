// Verify a deployed private worker without uploading an APK or invoking AI.
const url=process.env.REVAPK_HEALTH_URL,token=process.env.REVAPK_TOKEN;
if(!url||!token)throw Error('Set REVAPK_HEALTH_URL and REVAPK_TOKEN');
const base=new URL(url);
if(base.protocol!=='https:'||base.username||base.password||base.search||base.hash)
  throw Error('Worker URL must be HTTPS');
const response=await fetch(base.href.replace(/\/+$/,'')+'/v1/health',{
  headers:{Authorization:'Bearer '+token},redirect:'error',signal:AbortSignal.timeout(15000)});
if(!response.ok)throw Error('Health check HTTP '+response.status);
const result=await response.json();
if(result.status!=='ok'||result.audit!==true)throw Error('Unexpected worker health');
console.log(JSON.stringify({status:result.status,audit:result.audit,
  review:result.reviews===true,ai:result.explain===true},null,2));
