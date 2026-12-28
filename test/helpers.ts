import { DatabaseSync } from 'node:sqlite';
import { emptyRecipe, Recipe } from '../src/core/recipe';
import { Db } from '../src/core/store';

export const recipe = (over: Partial<Recipe> = {}): Recipe => ({ ...emptyRecipe('a', 1), title: 'Miso chicken', ...over });

export function nodeDb(raw = new DatabaseSync(':memory:')): Db {
  return {
    exec: (s) => raw.exec(s),
    run: (s, p) => void raw.prepare(s).run(...p),
    all: <T>(s: string, p: (string | number)[] = []) => raw.prepare(s).all(...p) as T[],
  };
}
