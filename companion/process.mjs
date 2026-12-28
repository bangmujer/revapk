// Bounded subprocess runner for locally installed, trusted tools.
import { spawn } from 'node:child_process';
import { isAbsolute } from 'node:path';
import { access } from 'node:fs/promises';
import { constants } from 'node:fs';

export async function executable(path, label) {
  if (!path || !isAbsolute(path)) throw new Error(`Set ${label} to an absolute executable path`);
  await access(path, constants.X_OK);
  return path;
}

export function invoke(command, args, { cwd, env = process.env, timeout = 180_000,
  maxOutput = 2 * 1024 * 1024 } = {}) {
  return new Promise((resolve, reject) => {
    const child = spawn(command, args, { cwd, env, shell: false, stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true });
    const stdout = [], stderr = [];
    let size = 0, failure;
    const stop = message => {
      failure ??= new Error(message);
      child.kill('SIGKILL');
    };
    const timer = setTimeout(() => stop('Tool timeout'), timeout);
    const collect = target => chunk => {
      size += chunk.length;
      if (size > maxOutput) stop('Tool output limit exceeded');
      else target.push(chunk);
    };
    child.stdout.on('data', collect(stdout));
    child.stderr.on('data', collect(stderr));
    child.once('error', e => { clearTimeout(timer); reject(e); });
    child.once('close', code => {
      clearTimeout(timer);
      if (failure) reject(failure);
      else if (code !== 0) reject(new Error(`Tool failed with exit code ${code}`));
      else resolve({ stdout: Buffer.concat(stdout).toString('utf8'),
        stderr: Buffer.concat(stderr).toString('utf8') });
    });
  });
}
