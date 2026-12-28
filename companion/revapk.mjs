// Desktop toolchain entrypoint. All signing happens locally using user's key.
import { Toolchain } from './workspace.mjs';
import { smokeTest } from './smoke.mjs';
import { debugOwnApp } from './debugger.mjs';
const t = new Toolchain({
  apktool: process.env.REVAPK_APKTOOL, jadx: process.env.REVAPK_JADX,
  zipalign: process.env.REVAPK_ZIPALIGN, apksigner: process.env.REVAPK_APKSIGNER,
});
const [command, ...args] = process.argv.slice(2);
try {
  let result;
  if (command === 'doctor' && args.length === 0) result = await t.doctor();
  else if (command === 'decode' && (args.length === 2 || (args.length === 3 && args[2] === '--java')))
    result = await t.decode(args[0], args[1], { java:args[2] === '--java' });
  else if (['rebuild','sign'].includes(command) && (args.length === 4 || (args.length === 5 && args[4] === '--v4')))
    result = await t[command](args[0],args[1],{ keystore:args[2],alias:args[3],v4:args[4]==='--v4' });
  else if (command === 'verify' && (args.length === 1 || (args.length === 2 && args[1] === '--v4'))) result = await t.verify(args[0],{v4:args[1]==='--v4'});
  else if (command === 'smoke' && (args.length === 5 || (args.length === 7 && args[5] === '--observe')) && args[4] === '--disposable-emulator')
    result = await smokeTest(args[0], {
      adb:process.env.REVAPK_ADB, aapt:process.env.REVAPK_AAPT,
      apksigner:process.env.REVAPK_APKSIGNER, serial:args[1],
      packageName:args[2], activity:args[3], confirmed:true, observeSeconds:args.length===7?Number(args[6]):0,
    });
  else if(command==='debug'&&args.length===3&&args[2]==='--disposable-emulator')
    result=await debugOwnApp({adb:process.env.REVAPK_ADB,jdb:process.env.REVAPK_JDB,
      serial:args[0],packageName:args[1],confirmed:true});
  else {
    console.log('RevAPK local tools: doctor | decode <owned.apk> <new-project> [--java] | rebuild <project> <new.apk> <own.keystore> <alias> [--v4] | sign <aligned.apk> <new.apk> <own.keystore> <alias> [--v4] | verify <apk> [--v4] | smoke <debug.apk> <emulator-PORT> <package> <activity> --disposable-emulator [--observe 1-60] | debug <emulator-PORT> <own-debug-package> --disposable-emulator');
    if (command && command !== '--help') process.exitCode = 64;
  }
  if (result) console.log(JSON.stringify(result,null,2));
} catch (e) { console.error('RevAPK:',e.message); process.exitCode=1; }
