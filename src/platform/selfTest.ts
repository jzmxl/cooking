// Runs on a real iOS simulator in CI, to check the parts that only exist there.
import { File, Paths } from 'expo-file-system';
import { router } from 'expo-router';
import { askClaude } from '../core/claude';
import { emptyRecipe } from '../core/recipe';
import { library } from '../ui/library';
import { platform, restoreBackupFile, writeBackupFile } from './index';

const SERVER = 'http://localhost:8787';
const PNG = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

export async function selfTest() {
  const results: Record<string, string> = {};
  const check = async (name: string, run: () => Promise<boolean>) => {
    try {
      results[name] = (await run()) ? 'ok' : 'wrong result';
    } catch (e) {
      results[name] = `failed: ${e instanceof Error ? `${e.message} ${e.stack}` : e}`;
    }
  };
  const store = platform.openStore();
  const recipe = { ...emptyRecipe(platform.newId(), Date.now()), title: 'Self-test soup', ingredients: ['200 g leeks'] };

  await check('photo', async () => {
    const png = new File(Paths.cache, 'self-test.png');
    await png.write(Uint8Array.from(atob(PNG), (c) => c.charCodeAt(0)));
    recipe.cover = await platform.photos.keep(png.uri);
    return (await platform.photos.base64(recipe.cover)).startsWith('/9j/');
  });
  await check('store', async () => {
    store.save(recipe);
    return platform.openStore().get(recipe.id)?.title === recipe.title;
  });
  await check('backup', async () => {
    const file = new File(Paths.cache, 'self-test.zip');
    await writeBackupFile([recipe], file);
    store.remove(recipe.id);
    await platform.photos.remove(recipe.cover!);
    const out = await restoreBackupFile(file, store);
    return out.added === 1 && platform.photos.list().includes(recipe.cover!);
  });
  await check('claude', async () => {
    const reply = await askClaude({ apiKey: 'test', fetch: platform.fetch, baseURL: SERVER, maxRetries: 0 }, { recipe, earlier: [], request: 'miso chicken', attached: [{ name: 'x', base64: await platform.photos.base64(recipe.cover!) }] });
    return reply.recipe?.steps.length === 3;
  });
  await check('keychain', async () => {
    await platform.key.set('test');
    const same = (await platform.key.get()) === 'test';
    await platform.key.set(null);
    return same && (await platform.key.get()) === null;
  });
  await check('video', async () => {
    const file = await File.downloadFileAsync(`${SERVER}/video.mp4`, new File(Paths.cache, 'self-test.mp4'));
    await platform.key.set('test');
    library.start();
    const done = await library.fromVideo(file.uri, 'https://example.com/v');
    await platform.key.set(null);
    const made = library.openDraft()?.recipe;
    if (!done) throw new Error(library.lastError() ?? 'no draft');
    return made?.source === 'https://example.com/v' && platform.photos.list().includes(made.steps[1].photo ?? '') && !file.exists;
  });
  library.mark(recipe.id, { favourite: true });
  await new File(Paths.document, 'self-test.json').write(JSON.stringify(results, null, 1));
  // Leaves the written recipe on screen for the script's second picture.
  setTimeout(() => router.push('/draft'), 8000);
}
