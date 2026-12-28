// A stand-in for looking at the screens in a browser during development. Nothing is kept.
import { Recipe } from '../core/recipe';
import { Platform } from './types';

const photos = new Map<string, string>();
const newId = () => crypto.randomUUID();
let key: string | null = 'preview';

export const platform: Platform = {
  openStore() {
    const recipes = new Map<string, Recipe>();
    const values = new Map<string, string>();
    return {
      list: () => [...recipes.values()],
      get: (id) => recipes.get(id) ?? null,
      save: (r) => void recipes.set(r.id, r),
      remove: (id) => void recipes.delete(id),
      getValue: (k) => values.get(k) ?? null,
      setValue: (k, v) => void (v === null ? values.delete(k) : values.set(k, v)),
    };
  },
  photos: {
    list: () => [...photos.keys()],
    uri: (name) => photos.get(name) ?? '',
    base64: async () => 'QUJD',
    read: async () => null,
    write: async () => false,
    remove: async (name) => void photos.delete(name),
    async keep(uri) {
      const name = `${newId()}.jpg`;
      photos.set(name, uri);
      return name;
    },
    async pick() {
      return [await platform.photos.keep('/preview.jpg')];
    },
  },
  video: {
    pick: async () => '/preview.mp4',
    seconds: async () => 20,
    stills: async (_, times) => times.map(() => 'QUJD'),
    keepStills: (_, times) => Promise.all(times.map(() => platform.photos.keep('/preview.jpg'))),
    transcribe: async () => ({ status: 'ok', lines: [{ start: 1, text: 'Mix the miso and honey' }] }),
    discard: () => {},
  },
  key: { get: async () => key, set: async (v) => void (key = v) },
  backup: { share: async () => ({ missingPhotos: 0 }), pickAndRestore: async () => null },
  fetch: (...a) => fetch(...a),
  newId,
};
