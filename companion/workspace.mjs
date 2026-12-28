// Local authorized-input project lifecycle. Never overwrite original APKs.
import { constants, createReadStream } from 'node:fs';
import { access, copyFile, lstat, mkdir, mkdtemp, readFile, readdir, realpath, rename, rm, writeFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { validateApk } from './zip-guard.mjs';
import { executable, invoke } from './process.mjs';

export async function hash(path) {
  const digest = createHash('sha256');
  for await (const chunk of createReadStream(path)) digest.update(chunk);
  return digest.digest('hex');
}

async function requireNew(path) {
  try { await lstat(path); } catch (error) { if (error.code === 'ENOENT') return; throw error; }
  throw new Error('Destination already exists');
}

async function checkTree(root) {
  let items = 0, total = 0;
  const stack = [root];
  while (stack.length) {
    const current = stack.pop();
    const info = await lstat(current);
    if (++items > 100000 || info.isSymbolicLink() || (!info.isDirectory() && !info.isFile()))
      throw new Error('Unsupported project tree');
    if (info.isDirectory()) {
      for (const name of await readdir(current)) stack.push(join(current,name));
    } else {
      total += info.size;
      if (total > 1024*1024*1024) throw new Error('Project size limit exceeded');
    }
  }
}

// Verify the APK and, when requested, require explicit v4 verification.
async function verifySigned(run, signer, apk, v4, cwd) {
  const args = ['verify','--verbose','--print-certs'];
  if (v4) {
    const info = await lstat(apk+'.idsig');
    if (!info.isFile() || info.size < 1) throw new Error('Missing v4 sidecar');
    args.push('--v4-signature-file',apk+'.idsig');
  }
  const result = await run(signer,[...args,apk],{cwd});
  if (v4 && !/^Verified using v4 scheme \(APK Signature Scheme v4\): true\s*$/m.test(result.stdout))
    throw new Error('APK v4 signature was not verified');
  return result;
}

async function publishSigned(signed, output, v4) {
  await requireNew(output);
  if (v4) await requireNew(output+'.idsig');
  let apkCopied = false, sidecarCopied = false;
  try {
    await copyFile(signed,output,constants.COPYFILE_EXCL);
    apkCopied = true;
    if (v4) {
      await copyFile(signed+'.idsig',output+'.idsig',constants.COPYFILE_EXCL);
      sidecarCopied = true;
    }
    return { output, sha256:await hash(output), signatureVerified:true,
      v4Verified:v4, ...(v4 ? {idsig:output+'.idsig',idsigSha256:await hash(output+'.idsig')} : {}),
      runtimeTested:false };
  } catch (error) {
    if (sidecarCopied) await rm(output+'.idsig',{force:true});
    if (apkCopied) await rm(output,{force:true});
    throw error;
  }
}

async function signCopy(run, signer, input, signed, key, alias, env, v4, work) {
  if (!alias || alias.length > 256 || !env.REVAPK_KS_PASS)
    throw new Error('Own keystore alias and password environment required');
  await run(signer,['sign','--ks',key,'--ks-key-alias',alias,
    '--ks-pass','env:REVAPK_KS_PASS','--key-pass','env:REVAPK_KEY_PASS',
    '--v1-signing-enabled','true','--v2-signing-enabled','true',
    '--v3-signing-enabled','true','--v4-signing-enabled',String(v4),'--out',signed,input],
    {cwd:work,env:{...env,REVAPK_KEY_PASS:env.REVAPK_KEY_PASS ?? env.REVAPK_KS_PASS}});
  await validateApk(signed);
  await verifySigned(run,signer,signed,v4,work);
}

export class Toolchain {
  constructor({ apktool, jadx, zipalign, apksigner, run = invoke } = {}) {
    Object.assign(this, { apktool, jadx, zipalign, apksigner, run });
  }

  async doctor() {
    const results = {};
    for (const [label, value] of Object.entries({ apktool: this.apktool, jadx: this.jadx,
      zipalign: this.zipalign, apksigner: this.apksigner })) {
      try { await executable(value, label); results[label] = 'configured'; }
      catch { results[label] = 'missing'; }
    }
    return results;
  }

  async decode(input, destination, { java = false } = {}) {
    const original = await realpath(input);
    const target = resolve(destination);
    await requireNew(target);
    await validateApk(original);
    const apktool = await executable(this.apktool, 'REVAPK_APKTOOL');
    const jadx = java ? await executable(this.jadx, 'REVAPK_JADX') : null;
    const temp = await mkdtemp(join(dirname(target), '.revapk-decode-'));
    try {
      const backup = join(temp, 'original.apk');
      const digest = await hash(original);
      await copyFile(original, backup, constants.COPYFILE_EXCL);
      if (await hash(backup) !== digest) throw new Error('Original changed during copy');
      await validateApk(backup);
      const decoded = join(temp, 'decoded');
      await this.run(apktool, ['d', '-o', decoded, backup], { cwd: temp });
      await access(join(decoded, 'AndroidManifest.xml'), constants.R_OK);
      if (jadx) {
        await this.run(jadx, ['-d', join(temp,'java'), backup], { cwd: temp });
        await access(join(temp,'java'), constants.R_OK);
      }
      await checkTree(temp);
      await writeFile(join(temp, 'project.json'), JSON.stringify({
        version: 1, originalSha256: digest, decoded: true, java,
      }, null, 2), { flag: 'wx', mode: 0o600 });
      await requireNew(target);
      await rename(temp, target);
      return { project: target, originalSha256: digest, decoded: true, java };
    } catch (error) { await rm(temp, { recursive:true, force:true }); throw error; }
  }

  async rebuild(project, destination, { keystore, alias, v4 = false, env = process.env } = {}) {
    const root = await realpath(project), output = resolve(destination);
    if (output === root || !output.toLowerCase().endsWith('.apk') || !relative(root,output).startsWith('..'+sep))
      throw new Error('Output must be a new APK outside the project');
    await requireNew(output);
    if (v4) await requireNew(output+'.idsig');
    await checkTree(root);
    const metadata = JSON.parse(await readFile(join(root,'project.json'),'utf8'));
    const backup = join(root,'original.apk');
    if (metadata.version !== 1 || await hash(backup) !== metadata.originalSha256)
      throw new Error('Project original backup mismatch');
    const apktool = await executable(this.apktool,'REVAPK_APKTOOL');
    const zipalign = await executable(this.zipalign,'REVAPK_ZIPALIGN');
    const signer = await executable(this.apksigner,'REVAPK_APKSIGNER');
    const key = await realpath(keystore);
    if (!alias || alias.length > 256 || !env.REVAPK_KS_PASS) throw new Error('Own keystore alias and password environment required');
    const work = await mkdtemp(join(dirname(output),'.revapk-build-'));
    try {
      const unsigned = join(work,'unsigned.apk'), aligned = join(work,'aligned.apk');
      const signed = join(work,'signed.apk');
      // Apktool may write temporary build files: work on a project copy.
      const { cp } = await import('node:fs/promises');
      const sources = join(work,'decoded');
      await cp(join(root,'decoded'), sources, { recursive:true, errorOnExist:true, force:false });
      await this.run(apktool,['b',sources,'-o',unsigned],{cwd:work});
      await validateApk(unsigned);
      await this.run(zipalign,['-f','4',unsigned,aligned],{cwd:work});
      await signCopy(this.run,signer,aligned,signed,key,alias,env,v4,work);
      return await publishSigned(signed,output,v4);
    } finally { await rm(work,{recursive:true,force:true}); }
  }

  // Sign an authorized, already aligned APK into a separate file.
  async sign(input, destination, {keystore, alias, v4 = false, env = process.env} = {}) {
    const source = await realpath(input), output = resolve(destination);
    if (!output.toLowerCase().endsWith('.apk')) throw new Error('Output must end in .apk');
    await requireNew(output);
    if (v4) await requireNew(output+'.idsig');
    await validateApk(source);
    const signer = await executable(this.apksigner,'REVAPK_APKSIGNER');
    const key = await realpath(keystore);
    const work = await mkdtemp(join(dirname(output),'.revapk-sign-'));
    try {
      const original = join(work,'input.apk'), signed = join(work,'signed.apk');
      const digest = await hash(source);
      await copyFile(source,original,constants.COPYFILE_EXCL);
      if (await hash(original) !== digest) throw new Error('Input changed during copy');
      await validateApk(original);
      await signCopy(this.run,signer,original,signed,key,alias,env,v4,work);
      return await publishSigned(signed,output,v4);
    } finally { await rm(work,{recursive:true,force:true}); }
  }

  async verify(input, {v4 = false} = {}) {
    const path = await realpath(input);
    await validateApk(path);
    const signer = await executable(this.apksigner,'REVAPK_APKSIGNER');
    const result = await verifySigned(this.run,signer,path,v4);
    return { sha256:await hash(path), signatureVerified:true,
      v4Verified:v4, ...(v4 ? {idsigSha256:await hash(path+'.idsig')} : {}),
      verifier:result.stdout };
  }
}
