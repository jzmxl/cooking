import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { applyReply, askClaude, photosUsed, Reply } from '../src/core/claude';
import { VideoNotes } from '../src/core/video';
import { recipe } from './helpers';
import { sse } from './fake-claude.mjs';

const step = (text: string, from_step: number | null = null, attached_photo: number | null = null) => ({ text, from_step, attached_photo });
const reply = (steps: ReturnType<typeof step>[]): Reply => ({ reply: 'Done.', recipe: { title: 'T', description: 'D', servings: 4, ingredients: ['1 egg'], steps, tags: ['x'] } });

async function against(status: number, body: string, video?: VideoNotes) {
  const seen: { body: any; headers: any }[] = [];
  const server = createServer((q, s) => {
    let raw = '';
    q.on('data', (d) => (raw += d)).on('end', () => {
      seen.push({ body: JSON.parse(raw), headers: q.headers });
      s.writeHead(status, { 'content-type': status === 200 ? 'text/event-stream' : 'application/json' }).end(body);
    });
  }).listen(0);
  const baseURL = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  try {
    const out = await askClaude({ apiKey: 'k', baseURL, maxRetries: 0 }, { recipe: recipe({ steps: [{ text: 'Fry', photo: 'p.jpg' }] }), earlier: ['less salt'], request: 'spicier', attached: [{ name: 'n.jpg', base64: 'QUJD' }], video }).then((v) => ({ v }), (e: Error) => ({ e }));
    return { ...out, seen } as { v?: Reply; e?: Error; seen: typeof seen };
  } finally {
    server.close();
  }
}
const err = (type: string, message: string) => JSON.stringify({ type: 'error', error: { type, message } });

test('sends the draft, history, request and photos; reads the reply', async () => {
  const { v, seen } = await against(200, sse(JSON.stringify(reply([step('Fry', 1)]))));
  assert.equal(v?.recipe?.title, 'T');
  const c = seen[0].body.messages[0].content;
  assert.equal(c[1].source.data, 'QUJD');
  for (const s of ['Miso chicken', 'less salt', 'spicier', '"has_photo":true']) assert.ok(c.at(-1).text.includes(s), s);
  assert.equal(seen[0].headers.authorization, 'Bearer k');
  assert.equal(seen[0].body.output_config.format.type, 'json_schema');
});
test('problems become plain messages', async () => {
  const good = JSON.stringify(reply([]));
  for (const [status, body, want] of [
    [200, sse(good.slice(0, 40), 'max_tokens'), /Try again/],
    [200, sse('', 'refusal'), /wording it differently/],
    [200, sse('', 'schema_enforcement_failed'), /Try again/],
    [200, sse('{"reply":1}'), /Try again/],
    [401, err('authentication_error', 'bad'), /Check it in Settings/],
    [400, err('invalid_request_error', 'Your credit balance is too low'), /out of credit/],
    [429, err('rate_limit_error', 'slow'), /Wait a minute/],
    [529, err('overloaded_error', 'busy'), /busy/],
  ] as [number, string, RegExp][]) {
    const { e } = await against(status, body);
    assert.match(e?.message ?? 'no error', want);
  }
});
test('no connection', async () => {
  await assert.rejects(askClaude({ apiKey: 'k', baseURL: 'http://127.0.0.1:1', maxRetries: 0 }, { recipe: recipe(), earlier: [], request: 'x', attached: [] }), /internet connection/);
});
test('photos follow their step, new ones attach once, dropped ones are counted', () => {
  const r = recipe({ steps: [{ text: 'A', photo: 'a' }, { text: 'B', photo: 'b' }, { text: 'C', photo: 'c' }] });
  const out = applyReply(r, reply([step('B2', 2), step('New', null, 1), step('Again', null, 1), step('A1', 1), step('A2', 1), step('?', 99, 99)]), ['n']);
  assert.deepEqual(out.recipe.steps.map((s) => s.photo), ['b', 'n', null, 'a', null, null]);
  assert.equal(out.lostPhotos, 1);
  assert.equal(out.recipe.id, r.id);
});
test('an answer without a recipe leaves the draft alone', () => {
  const r = recipe();
  assert.equal(applyReply(r, { reply: 'Yes.', recipe: null }, ['n']).recipe, r);
});
test('a video sends timed stills, speech and caption', async () => {
  const { seen } = await against(200, sse(JSON.stringify(reply([]))), { times: [65], transcript: { status: 'ok', lines: [{ start: 61, text: 'add miso' }] }, caption: 'best ramen' });
  const c = seen[0].body.messages[0].content;
  assert.equal(c[0].text, 'Still 1, at 1:05:');
  for (const s of ['[1:01] add miso', 'best ramen']) assert.ok(c.at(-1).text.includes(s), s);
});
test('only the stills used are kept, and land on their steps', () => {
  const r = reply([step('A', null, 3), step('B'), step('C', null, 1), step('D', null, 3), step('E', null, 9)]);
  assert.deepEqual(photosUsed(r, 4), [2, 0]);
  assert.deepEqual(applyReply(recipe(), r, ['x', '', 'z', '']).recipe.steps.map((s) => s.photo), ['z', null, 'x', null, null]);
});
