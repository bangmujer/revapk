import test from 'node:test';
import assert from 'node:assert/strict';
import { debugOwnApp } from '../debugger.mjs';
test('debug launcher scopes JDWP to debuggable emulator app and removes exact forward',async()=>{
  const calls=[];
  const run=async(_,args)=>{
    calls.push(args);
    let stdout='';
    if(args.includes('getprop'))stdout='1';
    if(args.includes('dumpsys'))stdout=' flags=[ DEBUGGABLE HAS_CODE ]';
    if(args.includes('pidof'))stdout='1234';
    if(args.at(-1)==='jdwp')stdout='1234\n9876';
    if(args.includes('tcp:0'))stdout='43210';
    return {stdout};
  };
  const options={adb:process.execPath,jdb:process.execPath,serial:'emulator-5554',
    packageName:'com.example.owned',confirmed:true,run,attach:async(_,port)=>{assert.equal(port,'43210');return 0;}};
  assert.equal((await debugOwnApp(options)).exitCode,0);
  assert.deepEqual(calls.at(-1),['-s','emulator-5554','forward','--remove','tcp:43210']);
  await assert.rejects(debugOwnApp({...options,serial:'physical-device'}),/emulator/);
  await assert.rejects(debugOwnApp({...options,run:async(_,args)=>args.includes('dumpsys')?{stdout:'flags=[ HAS_CODE ]'}:run(_,args)}),/debuggable/);
});
