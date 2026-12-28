import { z } from 'zod';
import { photosOf, Recipe, RecipeSchema } from './recipe';
import { Store } from './store';
import { Entry, listZip, readEntry, Sink, Source, ZipWriter } from './zip';

export interface PhotoFiles {
  read(name: string): Promise<Uint8Array | null>;
  /** Returns true if it wrote a new file, false if that photo was already there. */
  write(name: string, data: Uint8Array): Promise<boolean>;
  remove(name: string): Promise<void>;
}

const BackupSchema = z.object({ app: z.literal('recipe-book'), version: z.literal(1), recipes: z.array(RecipeSchema) });
const PHOTO = /^photos\/([A-Za-z0-9-]+\.jpg)$/;

export async function writeBackup(recipes: Recipe[], photos: PhotoFiles, sink: Sink): Promise<{ missingPhotos: number }> {
  const zip = new ZipWriter(sink);
  await zip.add('recipes.json', new TextEncoder().encode(JSON.stringify({ app: 'recipe-book', version: 1, recipes }, null, 1)));
  let missingPhotos = 0;
  for (const name of new Set(recipes.flatMap(photosOf))) {
    const data = await photos.read(name);
    if (data) await zip.add(`photos/${name}`, data);
    else missingPhotos++;
  }
  await zip.finish();
  return { missingPhotos };
}

export interface RestoreResult { added: number; copies: number; skipped: number }

/** Adds a backup to the library. Existing recipes are never changed; a differing one comes back as a copy. */
export async function restoreBackup(src: Source, store: Store, photos: PhotoFiles): Promise<RestoreResult> {
  let entries: Map<string, Entry>;
  let recipes: Recipe[];
  try {
    entries = new Map((await listZip(src)).map((e) => [e.name, e]));
    const json = await readEntry(src, entries.get('recipes.json')!);
    recipes = BackupSchema.parse(JSON.parse(new TextDecoder().decode(json))).recipes;
  } catch {
    throw new Error("That file isn't a recipe backup, or it's damaged. Nothing was changed.");
  }

  const result: RestoreResult = { added: 0, copies: 0, skipped: 0 };
  const toSave: Recipe[] = [];
  for (const r of recipes) {
    const existing = store.get(r.id);
    if (!existing) {
      toSave.push(r);
      result.added++;
    } else if (JSON.stringify(existing) === JSON.stringify(RecipeSchema.parse(r))) {
      result.skipped++;
    } else {
      // A fixed id, so that restoring the same backup twice makes one copy.
      const id = `${r.id}-${r.updatedAt}`;
      if (store.get(id)) result.skipped++;
      else {
        toSave.push({ ...r, id, title: `${r.title} (from backup)` });
        result.copies++;
      }
    }
  }

  const written: string[] = [];
  try {
    for (const name of new Set(toSave.flatMap(photosOf))) {
      const e = entries.get(`photos/${name}`);
      if (e && PHOTO.test(e.name) && (await photos.write(name, await readEntry(src, e)))) written.push(name);
    }
  } catch {
    for (const name of written) await photos.remove(name);
    throw new Error("A photo in that backup couldn't be read or saved. Nothing was changed.");
  }
  toSave.forEach((r) => store.save(r));
  return result;
}
