// Explicit, disposable-emulator smoke test for developer-owned debug APKs.
import { realpath } from 'node:fs/promises';
import { executable, invoke } from './process.mjs';
import { validateApk } from './zip-guard.mjs';

const packagePattern = /^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+$/;
const activityPattern = /^[A-Za-z_.$][A-Za-z0-9_.$]*$/;

// No root, no hooks, no downgrade, no reinstall, no dumping application data.
export async function smokeTest(input, {
  adb, aapt, apksigner, serial, packageName, activity, confirmed = false, run = invoke,
} = {}) {
  if (!confirmed || !/^emulator-[0-9]{4,6}$/.test(serial ?? '') ||
      !packagePattern.test(packageName ?? '') || !activityPattern.test(activity ?? ''))
    throw new Error('Explicit disposable-emulator confirmation, package and activity required');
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
    const alive = /^\d+(?:\s+\d+)*$/.test((await cmd(['shell','pidof',packageName])).stdout.trim());
    if (!alive) throw new Error('App process not observed after launch');
    result = { package:packageName, emulator:serial, installed:true, launched:true,
      processObserved:true, limitations:'Immediate launch only; not a full behavior or security test.' };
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
