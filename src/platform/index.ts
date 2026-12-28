import { randomUUID } from 'expo-crypto';
import * as DocumentPicker from 'expo-document-picker';
import { fetch as expoFetch } from 'expo/fetch';
import { Directory, File, FileMode, Paths } from 'expo-file-system';
import { ImageManipulator, SaveFormat } from 'expo-image-manipulator';
import * as ImagePicker from 'expo-image-picker';
import * as SecureStore from 'expo-secure-store';
import * as Sharing from 'expo-sharing';
import { openDatabaseSync } from 'expo-sqlite';
import { restoreBackup, writeBackup } from '../core/backup';
import { Recipe } from '../core/recipe';
import { openSqlStore, Store } from '../core/store';
import VideoReader from '../../modules/video-reader';
import { Platform } from './types';

const KEY = 'anthropic-api-key';
const MAX_SIDE = 1600;

const dir = new Directory(Paths.document, 'photos');
if (!dir.exists) dir.create({ intermediates: true, idempotent: true });
const photo = (name: string) => new File(dir, name);

async function keep(uri: string): Promise<string> {
  const original = await ImageManipulator.manipulate(uri).renderAsync();
  const { width, height } = original;
  const image =
    Math.max(width, height) > MAX_SIDE
      ? await ImageManipulator.manipulate(original).resize(width > height ? { width: MAX_SIDE } : { height: MAX_SIDE }).renderAsync()
      : original;
  const saved = await image.saveAsync({ format: SaveFormat.JPEG, compress: 0.8 });
  const name = `${randomUUID()}.jpg`;
  await new File(saved.uri).move(photo(name));
  return name;
}

export async function writeBackupFile(recipes: Recipe[], file: File) {
  if (file.exists) file.delete();
  file.create();
  const handle = file.open(FileMode.WriteOnly);
  try {
    return await writeBackup(recipes, platform.photos, { write: (b) => handle.writeBytes(b) });
  } finally {
    handle.close();
  }
}

export async function restoreBackupFile(file: File, store: Store) {
  const handle = file.open(FileMode.ReadOnly);
  // Reads share one position in the file; restoring does them one at a time.
  const read = (offset: number, length: number) => {
    handle.offset = offset;
    return handle.readBytes(length);
  };
  try {
    return await restoreBackup({ size: file.size, read }, store, platform.photos);
  } finally {
    handle.close();
  }
}

export const platform: Platform = {
  openStore() {
    const db = openDatabaseSync('recipes.db');
    return openSqlStore({
      exec: (sql) => db.execSync(sql),
      run: (sql, params) => void db.runSync(sql, params),
      all: (sql, params = []) => db.getAllSync(sql, params),
    });
  },
  photos: {
    list: () => dir.list().map((f) => f.name),
    uri: (name) => photo(name).uri,
    base64: (name) => photo(name).base64(),
    read: async (name) => (photo(name).exists ? photo(name).bytes() : null),
    async write(name, data) {
      const file = photo(name);
      if (file.exists) return false;
      await file.write(data);
      return true;
    },
    async remove(name) {
      if (photo(name).exists) photo(name).delete();
    },
    keep,
    async pick(from, many) {
      if (from === 'camera' && !(await ImagePicker.requestCameraPermissionsAsync()).granted) {
        throw new Error('To take photos, allow camera access for this app in iPhone Settings.');
      }
      const result =
        from === 'camera'
          ? await ImagePicker.launchCameraAsync({ mediaTypes: ['images'] })
          : await ImagePicker.launchImageLibraryAsync({ mediaTypes: ['images'], allowsMultipleSelection: many, orderedSelection: many, selectionLimit: many ? 10 : 1 });
      const names: string[] = [];
      for (const a of result.canceled ? [] : result.assets) names.push(await keep(a.uri));
      return names;
    },
  },
  video: {
    async pick() {
      const result = await ImagePicker.launchImageLibraryAsync({ mediaTypes: ['videos'] });
      return result.canceled ? null : result.assets[0].uri;
    },
    seconds: (uri) => VideoReader.duration(uri),
    async stills(uri, times) {
      const files = (await VideoReader.stills(uri, times, 768)).map((f) => new File(f));
      try {
        return await Promise.all(files.map((f) => f.base64()));
      } finally {
        files.forEach((f) => f.delete());
      }
    },
    async keepStills(uri, times) {
      const names: string[] = [];
      for (const still of await VideoReader.stills(uri, times, MAX_SIDE)) {
        names.push(await keep(still));
        new File(still).delete();
      }
      return names;
    },
    transcribe: (uri) => VideoReader.transcribe(uri),
    discard(uri) {
      const file = new File(uri);
      if (file.exists) file.delete();
    },
  },
  key: {
    get: () => SecureStore.getItemAsync(KEY),
    set: (value) =>
      value
        ? SecureStore.setItemAsync(KEY, value, { keychainAccessible: SecureStore.WHEN_UNLOCKED_THIS_DEVICE_ONLY })
        : SecureStore.deleteItemAsync(KEY),
  },
  backup: {
    async share(recipes) {
      const file = new File(Paths.cache, `Recipes ${new Date().toISOString().slice(0, 10)}.zip`);
      const out = await writeBackupFile(recipes, file);
      await Sharing.shareAsync(file.uri, { mimeType: 'application/zip', UTI: 'public.zip-archive' });
      return out;
    },
    async pickAndRestore(store) {
      const picked = await DocumentPicker.getDocumentAsync({ type: 'application/zip', copyToCacheDirectory: true });
      return picked.canceled ? null : restoreBackupFile(new File(picked.assets[0].uri), store);
    },
  },
  fetch: expoFetch as unknown as typeof fetch,
  newId: randomUUID,
};
