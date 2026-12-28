/** A minimal ZIP reader and writer for uncompressed files, working piece by piece so photos never all sit in memory. */
export interface Sink { write(bytes: Uint8Array): Promise<void> }
export interface Source { size: number; read(offset: number, length: number): Promise<Uint8Array> }
export interface Entry { name: string; offset: number; size: number; crc: number }

const TABLE = Array.from({ length: 256 }, (_, n) => {
  for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1;
  return n >>> 0;
});
function crc32(b: Uint8Array): number {
  let c = 0xffffffff;
  for (let i = 0; i < b.length; i++) c = TABLE[(c ^ b[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function record(size: number, fields: [offset: number, bytes: 2 | 4, value: number][], tail = new Uint8Array(0)) {
  const out = new Uint8Array(size + tail.length);
  const view = new DataView(out.buffer);
  for (const [o, n, v] of fields) n === 2 ? view.setUint16(o, v, true) : view.setUint32(o, v, true);
  out.set(tail, size);
  return out;
}

const UTF8 = 0x0800;
const JAN_1_1980 = 0x21;

export class ZipWriter {
  private entries: Entry[] = [];
  private at = 0;
  constructor(private sink: Sink) {}

  private async put(b: Uint8Array) {
    await this.sink.write(b);
    this.at += b.length;
  }

  async add(name: string, data: Uint8Array) {
    const e = { name, offset: this.at, size: data.length, crc: crc32(data) };
    const n = new TextEncoder().encode(name);
    if (this.at + data.length > 0xf0000000 || this.entries.length >= 0xfff0) throw new Error('This library is too large for one backup file.');
    await this.put(record(30, [[0, 4, 0x04034b50], [4, 2, 20], [6, 2, UTF8], [12, 2, JAN_1_1980], [14, 4, e.crc], [18, 4, e.size], [22, 4, e.size], [26, 2, n.length]], n));
    await this.put(data);
    this.entries.push(e);
  }

  async finish() {
    const start = this.at;
    for (const e of this.entries) {
      const n = new TextEncoder().encode(e.name);
      await this.put(record(46, [[0, 4, 0x02014b50], [4, 2, 20], [6, 2, 20], [8, 2, UTF8], [14, 2, JAN_1_1980], [16, 4, e.crc], [20, 4, e.size], [24, 4, e.size], [28, 2, n.length], [42, 4, e.offset]], n));
    }
    const count = this.entries.length;
    await this.put(record(22, [[0, 4, 0x06054b50], [8, 2, count], [10, 2, count], [12, 4, this.at - start], [16, 4, start]]));
  }
}

const view = (b: Uint8Array) => new DataView(b.buffer, b.byteOffset, b.byteLength);

export async function listZip(src: Source): Promise<Entry[]> {
  const tailSize = Math.min(src.size, 65557);
  const tail = view(await src.read(src.size - tailSize, tailSize));
  let i = tail.byteLength - 22;
  while (i >= 0 && tail.getUint32(i, true) !== 0x06054b50) i--;
  if (i < 0) throw new Error('not a zip file');
  const count = tail.getUint16(i + 10, true);
  const dir = await src.read(tail.getUint32(i + 16, true), tail.getUint32(i + 12, true));
  const d = view(dir);
  const out: Entry[] = [];
  for (let at = 0, k = 0; k < count; k++) {
    if (d.getUint32(at, true) !== 0x02014b50) throw new Error('damaged zip file');
    if (d.getUint16(at + 10, true) !== 0) throw new Error('compressed zip file');
    const n = d.getUint16(at + 28, true);
    out.push({
      name: new TextDecoder().decode(dir.subarray(at + 46, at + 46 + n)),
      crc: d.getUint32(at + 16, true), size: d.getUint32(at + 24, true), offset: d.getUint32(at + 42, true),
    });
    at += 46 + n + d.getUint16(at + 30, true) + d.getUint16(at + 32, true);
  }
  return out;
}

export async function readEntry(src: Source, e: Entry): Promise<Uint8Array> {
  const h = view(await src.read(e.offset, 30));
  const data = await src.read(e.offset + 30 + h.getUint16(26, true) + h.getUint16(28, true), e.size);
  if (data.length !== e.size || crc32(data) !== e.crc) throw new Error(`damaged entry ${e.name}`);
  return data;
}
