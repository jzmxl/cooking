import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { test } from 'node:test';
import { MIGRATIONS, openSqlStore, unusedPhotos } from '../src/core/store';
import { nodeDb, recipe } from './helpers';

test('saves, replaces and removes; survives reopening', () => {
  const raw = new DatabaseSync(':memory:');
  const s = openSqlStore(nodeDb(raw));
  s.save(recipe());
  s.save(recipe({ title: "Mum's 🍲" }));
  s.setValue('draft', 'x');
  const again = openSqlStore(nodeDb(raw));
  assert.deepEqual(again.list(), [recipe({ title: "Mum's 🍲" })]);
  assert.equal(again.getValue('draft'), 'x');
  again.setValue('draft', null);
  again.remove('a');
  assert.equal(again.get('a'), null);
  assert.equal(again.getValue('draft'), null);
});
test('upgrades keep recipes, and a failed upgrade changes nothing', () => {
  const raw = new DatabaseSync(':memory:');
  openSqlStore(nodeDb(raw)).save(recipe());
  assert.throws(() => openSqlStore(nodeDb(raw), [...MIGRATIONS, 'CREATE TABLE extra (x); NOT SQL;']));
  const s = openSqlStore(nodeDb(raw), [...MIGRATIONS, 'CREATE TABLE extra (x)']);
  assert.deepEqual(s.list(), [recipe()]);
  assert.throws(() => openSqlStore(nodeDb(raw)), /newer version/);
});
test('unused photos', () => {
  assert.deepEqual(unusedPhotos(['a', 'b', 'c', 'd'], [recipe({ cover: 'a', steps: [{ text: '', photo: 'b' }] })], ['c']), ['d']);
});
test('recipes saved before links existed still open', () => {
  const raw = new DatabaseSync(':memory:');
  const s = openSqlStore(nodeDb(raw));
  const { source, ...old } = recipe();
  raw.prepare('INSERT INTO recipes VALUES (?, ?)').run('a', JSON.stringify(old));
  assert.deepEqual(s.list(), [recipe()]);
});
