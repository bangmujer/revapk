// Explicit, disposable-emulator smoke test for developer-owned debug APKs.
import { realpath } from 'node:fs/promises';
import { executable, invoke } from './process.mjs';
import { validateApk } from './zip-guard.mjs';

const packagePattern = /^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+$/;
const activityPattern = /^[A-Za-z_.$][A-Za-z0-9_.$]*$/;

// No root, no hooks, no downgrade, no reinstall, no dumping application data.
export async function smokeTest(input, {
  adb, aapt, apksigner, serial, packageName, activity, confirmed = false, observeSeconds = 0,
  run = invoke, sleep = ms => new Promise(resolve => setTimeout(resolve, ms)),
} = {}) {
  if (!confirmed || !/^emulator-[0-9]{4,6}$/.test(serial ?? '') ||
      !packagePattern.test(packageName ?? '') || !activityPattern.test(activity ?? ''))
    throw new Error('Explicit disposable-emulator confirmation, package and activity required');
  if(!Number.isInteger(observeSeconds)||observeSeconds<0||observeSeconds>60)
    throw new Error('Observe duration must be 0–60 seconds');
  const fullActivity = activity.startsWith('.') ? packageName + activity : activity;
  if (!fullActivity.startsWith(packageName + '.'))
    throw new Error('Activity must belong to the supplied package');
  const path = await realpath(input);
  await validateApk(path);
  const adbTool = await executable(adb, 'REVAPK_ADB');
  const aaptTool = await executable(aapt, 'REVAPK_AAPT');
  const signer = await executable(apksigner, 'REVAPK_APKSIGNER');
  const cmd = args => run(adbTool, ['-s', serial, ...args], { timeout: 60000 });
  const badging = (await run(aaptTool, ['dump', 'badging', path])).stdout;
  const name = /^package: name='([^']+)'/m.exec(badging)?.[1];
  if (name !== packageName || !/^application-debuggable\s*$/m.test(badging))
    throw new Error('Selected APK must be the explicitly named debuggable developer build');
  await run(signer, ['verify', '--verbose', path]);
  if ((await cmd(['shell','getprop','ro.kernel.qemu'])).stdout.trim() !== '1')
    throw new Error('Target is not a recognized test emulator');
  const existing = (await cmd(['shell','pm','list','packages',packageName])).stdout;
  if (existing.split(/\r?\n/).some(line => line.trim() === 'package:' + packageName))
    throw new Error('Package already installed; use an empty/disposable emulator');
  let installed = false, failure, result;
  try {
    const installation = await cmd(['install', path]);
    if (!/^Success\s*$/m.test(installation.stdout)) throw new Error('Installation not confirmed');
    installed = true;
    const launch = (await cmd(['shell','am','start','-W','-n',packageName+'/'+fullActivity])).stdout;
    const launched = /^Status:\s*ok\s*$/im.test(launch) && !/^Error/im.test(launch);
    if (!launched) throw new Error('Launch not confirmed');
    const initial = (await cmd(['shell','pidof',packageName])).stdout.trim();
    if (!/^\d+(?:\s+\d+)*$/.test(initial)) throw new Error('App process not observed after launch');
    const timeline=[{elapsedSeconds:0,processObserved:true}];
    // A bounded observation of the selected debug process; no raw log or heap data.
    let debugTransportObserved=null,logLevelCounts=null;
    if(observeSeconds>0){
      const pid=initial.split(/\s+/)[0];
      try{
        const jdwp=(await cmd(['jdwp'])).stdout.trim().split(/\s+/);
        debugTransportObserved=jdwp.includes(pid);
      }catch{debugTransportObserved=null;}
      for(let seconds=1;seconds<=observeSeconds;seconds++){
        await sleep(1000);
        let current='';
        try{current=(await cmd(['shell','pidof',packageName])).stdout.trim();}catch{current='';}
        const observed=current.split(/\s+/).includes(pid);
        timeline.push({elapsedSeconds:seconds,processObserved:observed});
        if(!observed)break;
      }
      try{
        const log=(await cmd(['logcat','-d','-t','200','--pid='+pid,'-v','brief'])).stdout;
        logLevelCounts={V:0,D:0,I:0,W:0,E:0,F:0};
        for(const line of log.split(/\r?\n/)){
          const level=/^([VDIWEF])\//.exec(line)?.[1];
          if(level)logLevelCounts[level]++;
        }
      }catch{logLevelCounts=null;}
    }
    result = { package:packageName, emulator:serial, installed:true, launched:true,
      processObserved:true, timeline, debugTransportObserved, logLevelCounts,
      observedUntilEnd:timeline.at(-1).processObserved,
      limitations:observeSeconds?'Process presence and last 200 filtered log records only; no debugger attach or behavior/security proof.':'Immediate launch only; not a full behavior or security test.' };
  } catch (e) { failure = e; }
  finally {
    if (installed) {
      try {
        const cleanup = await cmd(['uninstall',packageName]);
        if (!/^Success\s*$/m.test(cleanup.stdout)) throw new Error('Uninstall not confirmed');
      } catch { failure = new Error('Test package cleanup failed; inspect disposable emulator manually'); }
    }
  }
  if (failure) throw failure;
  return {...result, cleanedUp:true};
}
