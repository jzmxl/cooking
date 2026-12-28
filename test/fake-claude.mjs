// Stands in for the Claude API in tests. Run directly, it serves one fixed recipe on port 8787.
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';

export function sse(text, stop_reason = 'end_turn') {
  const usage = { input_tokens: 1, output_tokens: 1 };
  const events = [
    { type: 'message_start', message: { id: 'msg_1', type: 'message', role: 'assistant', model: 'fake', content: [], stop_reason: null, stop_sequence: null, usage } },
    ...(text ? [
      { type: 'content_block_start', index: 0, content_block: { type: 'text', text: '' } },
      ...text.match(/[^]{1,60}/g).map((t) => ({ type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text: t } })),
      { type: 'content_block_stop', index: 0 },
    ] : []),
    { type: 'message_delta', delta: { stop_reason, stop_sequence: null }, usage },
    { type: 'message_stop' },
  ];
  return events.map((e) => `event: ${e.type}\ndata: ${JSON.stringify(e)}\n\n`).join('');
}

const SAMPLE = {
  reply: 'Here’s a quick miso chicken. The glaze burns easily, so it goes on at the end.',
  recipe: {
    title: 'Miso-glazed chicken thighs',
    description: 'Sticky, savoury chicken with charred spring onions.',
    servings: 2,
    ingredients: ['4 boneless chicken thighs', '2 tbsp white miso', '1 tbsp honey', '1½ tsp rice vinegar', '6 spring onions', 'a pinch of chilli flakes'],
    steps: [
      { text: 'Stir the miso, honey, vinegar and chilli flakes into a smooth glaze.', from_step: null, attached_photo: null },
      { text: 'Fry the chicken skin side down over medium heat until deep golden, 8 to 10 minutes. Turn and cook 5 minutes more, until it reaches 74°C inside.', from_step: null, attached_photo: 1 },
      { text: 'Brush on the glaze, add the spring onions and cook 1 to 2 minutes, turning, until sticky and lightly charred.', from_step: null, attached_photo: null },
    ],
    tags: ['chicken', 'miso', 'weeknight'],
  },
};

if (process.argv[1]?.endsWith('fake-claude.mjs')) {
  createServer((q, s) => {
    const cors = { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*' };
    if (q.method === 'OPTIONS') return s.writeHead(204, cors).end();
    if (q.url === '/video.mp4') return s.writeHead(200, { 'content-type': 'video/mp4' }).end(readFileSync(new URL('video.mp4', import.meta.url)));
    q.resume().on('end', () => s.writeHead(200, { ...cors, 'content-type': 'text/event-stream' }).end(sse(JSON.stringify(SAMPLE))));
  }).listen(8787);
}
