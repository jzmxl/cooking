import assert from 'node:assert/strict';
import { test } from 'node:test';
import { findLink, isTikTok, stillTimes, tikTokCaption } from '../src/core/video';

test('stills are spread over the whole video, within limits', () => {
  assert.deepEqual(stillTimes(4), [0.5, 1.5, 2.5, 3.5]);
  assert.equal(stillTimes(40).length, 20);
  const long = stillTimes(300);
  assert.equal(long.length, 30);
  assert.ok(long[0] > 0 && long[29] < 300);
});
test('finds links in pasted text', () => {
  assert.equal(findLink('Check this out! https://vm.tiktok.com/ZM123/ so good'), 'https://vm.tiktok.com/ZM123/');
  assert.equal(findLink('www.tiktok.com/@a/video/1'), 'https://www.tiktok.com/@a/video/1');
  assert.equal(findLink('chicken'), null);
  assert.ok(isTikTok('https://vm.tiktok.com/x') && !isTikTok('https://eviltiktok.com/x') && !isTikTok('https://a.com/tiktok.com/x'));
});
test('captions: direct, through a short link, missing, or offline', async () => {
  const seen: string[] = [];
  const get = (async (u: string) => {
    seen.push(u);
    if (u.includes('oembed')) return { ok: true, json: async () => (u.includes('video%2F2') ? { title: ' Miso ramen ' } : {}) };
    return { ok: true, url: 'https://www.tiktok.com/@a/video/2?x=1' };
  }) as unknown as typeof fetch;
  assert.equal(await tikTokCaption('https://www.tiktok.com/@a/video/2', get), 'Miso ramen');
  assert.equal(await tikTokCaption('https://www.tiktok.com/@a/video/3', get), null);
  assert.equal(await tikTokCaption('https://vm.tiktok.com/ZM1/', get), 'Miso ramen');
  assert.ok(!seen.at(-1)!.includes('x%3D1'));
  assert.equal(await tikTokCaption('https://vm.tiktok.com/ZM1/', async () => { throw new Error('offline'); }), null);
});
