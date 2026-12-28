// Interactive JDB for own running debuggable app on a disposable Android emulator.
// No automatic memory reads, breakpoints, hooks or application data access.
import { spawn } from 'node:child_process';
import { executable,invoke } from './process.mjs';
const pkg=/^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+$/;

function attachTerminal(jdb,port){
  if(!process.stdin.isTTY||!process.stdout.isTTY)throw Error('Open a private interactive terminal for JDB');
  return new Promise((resolve,reject)=>{
    const child=spawn(jdb,['-attach','127.0.0.1:'+port],{stdio:'inherit',shell:false});
    const interrupt=()=>child.kill('SIGINT');
    const terminate=()=>child.kill('SIGTERM');
    process.on('SIGINT',interrupt);process.on('SIGTERM',terminate);
    const cleanup=()=>{process.off('SIGINT',interrupt);process.off('SIGTERM',terminate);};
    child.once('error',e=>{cleanup();reject(e);});
    child.once('close',code=>{cleanup();resolve(code);});
  });
}
export async function debugOwnApp({adb,jdb,serial,packageName,confirmed=false,run=invoke,attach=attachTerminal}){
  if(!confirmed||!/^emulator-\d{4,6}$/.test(serial??'')||!pkg.test(packageName??''))
    throw Error('Explicit disposable emulator and own debug package required');
  // Refuse remote ADB server connections. Forward is only on the local emulator host.
  if(process.env.ADB_SERVER_SOCKET||process.env.ANDROID_ADB_SERVER_ADDRESS)
    throw Error('Remote ADB configuration is not supported');
  const a=await executable(adb,'REVAPK_ADB'),j=await executable(jdb,'REVAPK_JDB');
  const cmd=args=>run(a,['-s',serial,...args],{timeout:15000,maxOutput:512*1024});
  if((await cmd(['shell','getprop','ro.kernel.qemu'])).stdout.trim()!=='1')throw Error('Not a recognized emulator');
  const packageInfo=(await cmd(['shell','dumpsys','package',packageName])).stdout;
  if(!/^\s*(?:pkgFlags|flags)=\[[^\]\r\n]*\bDEBUGGABLE\b[^\]\r\n]*\]/m.test(packageInfo))
    throw Error('Installed package is not explicitly debuggable');
  const pid=(await cmd(['shell','pidof',packageName])).stdout.trim();
  if(!/^\d{1,10}$/.test(pid))throw Error('Start exactly one process of your debug app first');
  const candidates=(await cmd(['jdwp'])).stdout.trim().split(/\s+/);
  if(!candidates.includes(pid))throw Error('No JDWP transport for selected process');
  let port;
  try{
    const result=(await cmd(['forward','tcp:0','jdwp:'+pid])).stdout.trim();
    if(!/^\d{1,5}$/.test(result)||Number(result)<1024||Number(result)>65535)
      throw Error('ADB did not return an allocated local port');
    port=result;
    return {exitCode:await attach(j,port),package:packageName,emulator:serial};
  }finally{if(port)await cmd(['forward','--remove','tcp:'+port]);}
}
