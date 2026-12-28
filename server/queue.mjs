// Single-owner, in-memory, bounded local audit queue with automatic deletion.
import { randomUUID } from 'node:crypto';
import { createWriteStream } from 'node:fs';
import { mkdir, rm } from 'node:fs/promises';
import { join } from 'node:path';
import { Transform } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import { validateApk } from '../companion/zip-guard.mjs';

export class AuditQueue {
  constructor({ root, audit, maxBytes = 64*1024*1024,
    maxJobs = 8, ttlMs = 3600_000, now = Date.now }) {
    Object.assign(this,{root,audit,maxBytes,maxJobs,ttlMs,now});
    this.jobs = new Map();
    this.running = false;
  }

  async accept(stream, length) {
    if (!Number.isSafeInteger(length) || length < 22 || length > this.maxBytes)
      throw Object.assign(new Error('Invalid APK upload length'),{status:413});
    await this.sweep();
    if (this.jobs.size >= this.maxJobs)
      throw Object.assign(new Error('Queue full'),{status:429});
    const id = randomUUID(), dir = join(this.root,id), input = join(dir,'input.apk');
    const job = {id,status:'receiving',created:this.now(),dir,input};
    this.jobs.set(id,job);
    try {
      await mkdir(dir,{recursive:false,mode:0o700});
      let bytes = 0;
      const limiter = new Transform({
        transform(chunk,_,done) {
          bytes += chunk.length;
          done(bytes > length ? new Error('Upload exceeds declared length') : null,chunk);
        },
      });
      await pipeline(stream,limiter,createWriteStream(input,{flags:'wx',mode:0o600}));
      if (bytes !== length) throw new Error('Incomplete upload');
      await validateApk(input,this.maxBytes);
      job.status='queued';
      void this.pump();
      return this.public(job);
    } catch {
      this.jobs.delete(id);
      await rm(dir,{recursive:true,force:true});
      throw Object.assign(new Error('APK upload rejected or invalid'),{status:400});
    }
  }

  async pump() {
    if (this.running) return;
    this.running=true;
    try {
      for (let job; (job=[...this.jobs.values()].find(j=>j.status==='queued'));) {
        job.status='running';
        try {
          const result = await this.audit(job.input);
          if (!result || typeof result !== 'object' || !/^[a-f0-9]{64}$/.test(result.sha256))
            throw new Error('Invalid audit result');
          job.result=result;
          job.status='complete';
        } catch { job.status='failed'; job.error='Audit failed; check server tool configuration'; }
        finally {
          job.finished=this.now();
          // Delete raw APK even if audit fails. Only static report stays in memory.
          await rm(job.dir,{recursive:true,force:true}).catch(()=>{});
        }
      }
    } finally { this.running=false; }
  }

  public(job) {
    return {id:job.id,status:job.status,created:job.created,
      ...(job.result ? {result:job.result} : {}),...(job.error ? {error:job.error} : {})};
  }

  get(id) { const job=this.jobs.get(id); return job ? this.public(job) : null; }

  async remove(id) {
    const job=this.jobs.get(id);
    if (!job) return false;
    if (['receiving','running'].includes(job.status)) throw Object.assign(new Error('Job in progress'),{status:409});
    this.jobs.delete(id);
    await rm(job.dir,{recursive:true,force:true});
    return true;
  }

  async sweep() {
    for (const job of this.jobs.values()) {
      if (job.finished && this.now()-job.finished >= this.ttlMs) await this.remove(job.id);
    }
  }
}
