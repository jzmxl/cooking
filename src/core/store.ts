import { photosOf, Recipe, RecipeSchema } from './recipe';

export interface Db {
  exec(sql: string): void;
  run(sql: string, params: (string | number)[]): void;
  all<T>(sql: string, params?: (string | number)[]): T[];
}

export interface Store {
  list(): Recipe[];
  get(id: string): Recipe | null;
  save(r: Recipe): void;
  remove(id: string): void;
  /** Small saved values, such as the unsaved draft. */
  getValue(key: string): string | null;
  setValue(key: string, value: string | null): void;
}

/** Each entry moves the database up one version. Only ever add to the end. */
export const MIGRATIONS = [
  `CREATE TABLE recipes (id TEXT PRIMARY KEY NOT NULL, data TEXT NOT NULL);
   CREATE TABLE kv (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL);`,
];

export function openSqlStore(db: Db, migrations = MIGRATIONS): Store {
  const { user_version: version } = db.all<{ user_version: number }>('PRAGMA user_version')[0];
  if (version > migrations.length) throw new Error('These recipes were saved by a newer version of the app. Install the latest version.');
  for (let v = version; v < migrations.length; v++) {
    db.exec('BEGIN');
    try {
      db.exec(migrations[v]);
      db.exec(`PRAGMA user_version = ${v + 1}`);
      db.exec('COMMIT');
    } catch (e) {
      db.exec('ROLLBACK');
      throw e;
    }
  }
  const read = (row: { data: string }) => RecipeSchema.parse(JSON.parse(row.data));
  return {
    list: () => db.all<{ data: string }>('SELECT data FROM recipes').map(read),
    get: (id) => db.all<{ data: string }>('SELECT data FROM recipes WHERE id = ?', [id]).map(read)[0] ?? null,
    save: (r) => db.run('INSERT OR REPLACE INTO recipes (id, data) VALUES (?, ?)', [r.id, JSON.stringify(RecipeSchema.parse(r))]),
    remove: (id) => db.run('DELETE FROM recipes WHERE id = ?', [id]),
    getValue: (key) => db.all<{ value: string }>('SELECT value FROM kv WHERE key = ?', [key])[0]?.value ?? null,
    setValue: (key, value) =>
      value === null
        ? db.run('DELETE FROM kv WHERE key = ?', [key])
        : db.run('INSERT OR REPLACE INTO kv (key, value) VALUES (?, ?)', [key, value]),
  };
}

/** Stored photos that nothing refers to any more. */
export function unusedPhotos(stored: string[], recipes: Recipe[], alsoUsed: string[]): string[] {
  const used = new Set([...recipes.flatMap(photosOf), ...alsoUsed]);
  return stored.filter((name) => !used.has(name));
}
