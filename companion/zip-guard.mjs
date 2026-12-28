// Validate ordinary APK ZIP central directory without extraction or inflation.
import { open } from 'node:fs/promises';

export const MAX_APK_SIZE = 256 * 1024 * 1024;
const MAX_EXPANDED = 1024 * 1024 * 1024;

export async function validateApk(path, maxBytes = MAX_APK_SIZE) {
  const handle = await open(path, 'r');
  try {
    const stat = await handle.stat();
    if (!stat.isFile() || stat.size < 22 || stat.size > maxBytes) throw new Error('APK size not supported');
    const read = async (position, length) => {
      const buffer = Buffer.alloc(length);
      const { bytesRead } = await handle.read(buffer, 0, length, position);
      if (bytesRead !== length) throw new Error('Truncated ZIP');
      return buffer;
    };
    const tail = await read(Math.max(0, stat.size - 65557), Math.min(stat.size, 65557));
    let end = -1;
    for (let i = tail.length - 22; i >= 0; i--) {
      if (tail.readUInt32LE(i) === 0x06054b50 && i + 22 + tail.readUInt16LE(i + 20) === tail.length) {
        end = i; break;
      }
    }
    if (end < 0) throw new Error('ZIP end missing');
    const count = tail.readUInt16LE(end + 10);
    const size = tail.readUInt32LE(end + 12), offset = tail.readUInt32LE(end + 16);
    if (tail.readUInt16LE(end+4) || tail.readUInt16LE(end+6) ||
        tail.readUInt16LE(end+8) !== count || count > 30000 || size > 24*1024*1024 ||
        offset + size > stat.size - tail.length + end) throw new Error('ZIP directory unsupported');
    const index = await read(offset, size);
    let p = 0, expanded = 0;
    const seen = new Set();
    for (let i = 0; i < count; i++) {
      if (p + 46 > size || index.readUInt32LE(p) !== 0x02014b50) throw new Error('Invalid ZIP index');
      const nameLen = index.readUInt16LE(p+28);
      const next = p+46+nameLen+index.readUInt16LE(p+30)+index.readUInt16LE(p+32);
      if (!nameLen || next > size || index.readUInt16LE(p+34) || (index.readUInt16LE(p+8)&1)) throw new Error('Unsupported entry');
      const name = new TextDecoder('utf-8', { fatal: true }).decode(index.subarray(p+46,p+46+nameLen));
      const parts = name.replace(/\/$/, '').split('/');
      const mode = index.readUInt32LE(p+38) >>> 16;
      if (parts.some(part => !part || part === '.' || part === '..') ||
          /[\\:\x00-\x1f]/.test(name) || seen.has(name) || (mode & 0xf000) === 0xa000)
        throw new Error('Unsafe ZIP path');
      seen.add(name);
      const compressed = index.readUInt32LE(p+20), uncompressed = index.readUInt32LE(p+24);
      const local = index.readUInt32LE(p+42), method = index.readUInt16LE(p+10);
      expanded += uncompressed;
      if (expanded > MAX_EXPANDED || compressed === 0xffffffff || local + 30 > offset || ![0,8].includes(method))
        throw new Error('ZIP entry exceeds limits');
      const localHeader = await read(local, 30);
      const ln = localHeader.readUInt16LE(26), extra = localHeader.readUInt16LE(28);
      if (localHeader.readUInt32LE(0) !== 0x04034b50 || localHeader.readUInt16LE(8) !== method ||
        (localHeader.readUInt16LE(6)&1) || local + 30 + ln + extra + compressed > offset ||
        !(await read(local+30,ln)).equals(index.subarray(p+46,p+46+nameLen)))
        throw new Error('Invalid local ZIP entry');
      p = next;
    }
    if (p !== size || !seen.has('AndroidManifest.xml')) throw new Error('APK manifest/index missing');
    return { entries: count, expanded, bytes: stat.size };
  } finally { await handle.close(); }
}
