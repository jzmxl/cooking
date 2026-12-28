import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { PhotoFiles, restoreBackup, writeBackup } from '../src/core/backup';
import { openSqlStore } from '../src/core/store';
import { Source } from '../src/core/zip';
import { nodeDb, recipe } from './helpers';

function photos(init: Record<string, Uint8Array> = {}) {
  const files = new Map(Object.entries(init));
  const p: PhotoFiles = {
    read: async (n) => files.get(n) ?? null,
    write: async (n, d) => !files.has(n) && !!files.set(n, d),
    remove: async (n) => void files.delete(n),
  };
  return { files, p };
}
const source = (b: Uint8Array): Source => ({ size: b.length, read: async (o, n) => b.slice(o, o + n) });
const jpg = Uint8Array.from({ length: 5000 }, (_, i) => (i * 31) % 256);
const r = recipe({ title: 'Crème', cover: 'c-1.jpg', steps: [{ text: 'Stir', photo: 's-1.jpg' }] });

async function make(recipes = [r]) {
  const chunks: Uint8Array[] = [];
  const out = await writeBackup(recipes, photos({ 'c-1.jpg': jpg, 's-1.jpg': jpg }).p, { write: async (b) => void chunks.push(b) });
  return { bytes: new Uint8Array(Buffer.concat(chunks)), ...out };
}

test('round trip into an empty library, readable by other tools', async () => {
  const { bytes, missingPhotos } = await make();
  assert.equal(missingPhotos, 0);
  const file = join(mkdtempSync(join(tmpdir(), 'bk-')), 'b.zip');
  writeFileSync(file, bytes);
  assert.match(execFileSync('unzip', ['-t', file], { encoding: 'utf8' }), /No errors detected/);
  const store = openSqlStore(nodeDb());
  const { files, p } = photos();
  assert.deepEqual(await restoreBackup(source(bytes), store, p), { added: 1, copies: 0, skipped: 0 });
  assert.deepEqual(store.list(), [r]);
  assert.deepEqual(files.get('s-1.jpg'), jpg);
});
test('never overwrites: identical is skipped, edited comes back as one copy', async () => {
  const { bytes } = await make();
  const store = openSqlStore(nodeDb());
  store.save(r);
  assert.equal((await restoreBackup(source(bytes), store, photos().p)).skipped, 1);
  store.save({ ...r, title: 'Mine', updatedAt: 9 });
  assert.equal((await restoreBackup(source(bytes), store, photos().p)).copies, 1);
  assert.equal((await restoreBackup(source(bytes), store, photos().p)).skipped, 1);
  assert.deepEqual(store.list().map((x) => x.title).sort(), ['Crème (from backup)', 'Mine']);
});
test('a damaged or wrong file changes nothing', async () => {
  const { bytes } = await make();
  const bad = bytes.slice();
  const at = Buffer.from(bytes).indexOf('photos/s-1.jpg') + 200;
  bad[at] ^= 1;
  for (const b of [bad, bytes.slice(0, 900), new Uint8Array(0), new TextEncoder().encode('hello '.repeat(50))]) {
    const store = openSqlStore(nodeDb());
    const { files, p } = photos();
    await assert.rejects(restoreBackup(source(b), store, p), /Nothing was changed/);
    assert.equal(store.list().length + files.size, 0);
  }
});
test('a missing photo is reported, not fatal', async () => {
  assert.equal((await make([{ ...r, cover: 'gone.jpg' }])).missingPhotos, 1);
});
