import assert from 'node:assert/strict';
import { test } from 'node:test';
import { coverOf, search, tidy } from '../src/core/recipe';
import { scaleLine } from '../src/core/scale';
import { recipe } from './helpers';

const book = [
  recipe({ id: '1', title: 'Glazed aubergine', ingredients: ['2 tbsp white miso'], updatedAt: 3 }),
  recipe({ id: '2', title: 'Miso ramen', tags: ['soup'], favourite: true, updatedAt: 1 }),
  recipe({ id: '3', title: 'Crème brûlée', wantToTry: true, updatedAt: 2 }),
];
const ids = (q: string, f: 'all' | 'favourites' | 'try' = 'all') => search(book, q, f).map((r) => r.id);

test('search covers titles, ingredients and tags, title first', () => {
  assert.deepEqual(ids('miso'), ['2', '1']);
  assert.deepEqual(ids('SOUP miso'), ['2']);
  assert.deepEqual(ids('creme brulee'), ['3']);
  assert.deepEqual(ids('beef'), []);
  assert.deepEqual(ids(''), ['1', '3', '2']);
});
test('filters', () => {
  assert.deepEqual(ids('', 'favourites'), ['2']);
  assert.deepEqual(ids('', 'try'), ['3']);
});
test('tidy drops blanks but keeps a photo-only step', () => {
  const r = tidy(recipe({ title: ' x ', ingredients: [' ', '1 egg '], tags: ['Soup', 'soup'], steps: [{ text: ' ', photo: null }, { text: '', photo: 'p.jpg' }] }));
  assert.deepEqual([r.title, r.ingredients, r.tags, r.steps], ['x', ['1 egg'], ['soup'], [{ text: '', photo: 'p.jpg' }]]);
  assert.equal(coverOf(r), 'p.jpg');
});

for (const [line, factor, want] of [
  ['200 g chicken', 2, '400 g chicken'], ['200g chicken', 1.5, '300g chicken'], ['1 1/2 cups rice', 2, '3 cups rice'],
  ['½ onion', 3, '1½ onion'], ['1½ tsp salt', 2, '3 tsp salt'], ['1 egg', 0.5, '½ egg'], ['2-3 carrots', 2, '4-6 carrots'],
  ['2 to 3 limes', 2, '4 to 6 limes'], ['1 x 400g tin tomatoes', 2, '2 x 400g tin tomatoes'], ['1 (400 g) tin beans', 2, '2 (400 g) tin beans'],
  ['200g/7oz butter', 2, '400g/14oz butter'], ['2 cups (500 ml) stock', 2, '4 cups (1000 ml) stock'],
  ['1,000 ml water', 0.5, '500 ml water'], ['1,5 kg potatoes', 2, '3 kg potatoes'], ['0.5 l milk', 0.5, '0.25 l milk'],
  ['00 flour, 500 g', 2, '00 flour, 500 g'], ['a pinch of salt', 2, 'a pinch of salt'], ['7-up', 2, '7-up'],
  ['about 2 tbsp soy sauce (estimated)', 2, 'about 4 tbsp soy sauce (estimated)'], ['~100 g rice', 2, '~200 g rice'],
  ['1 cup flour', 1 / 3, '⅓ cup flour'], ['3 eggs', 1, '3 eggs'],
] as [string, number, string][]) {
  test(`scale ${line} by ${factor}`, () => assert.equal(scaleLine(line, factor), want));
}
