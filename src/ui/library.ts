import { useSyncExternalStore } from 'react';
import { applyReply, askClaude, photosUsed, Reply } from '../core/claude';
import { emptyRecipe, photosOf, Recipe, RecipeSchema, tidy } from '../core/recipe';
import { unusedPhotos } from '../core/store';
import { clock, findLink, isTikTok, MAX_SECONDS, speechNote, stillTimes, tikTokCaption, Transcript } from '../core/video';
import { platform } from '../platform';
import { choose } from './kit';

export interface Draft {
  recipe: Recipe;
  isNew: boolean;
  /** Changes when the recipe is replaced from outside the form, so that the form reloads. */
  revision: number;
  earlier: string[];
  message: string;
  attached: string[];
  reply: string | null;
  undo: Recipe[];
}
interface State {
  recipes: Recipe[];
  draft: Draft | null;
  asking: boolean;
  /** What is happening while a video is read. */
  stage: string | null;
  error: string | null;
}

const DRAFT = 'draft';
const store = platform.openStore();

function savedDraft(): Draft | null {
  const text = store.getValue(DRAFT);
  if (!text) return null;
  const d = JSON.parse(text) as Draft;
  // Parsing fills in anything an older version of the app didn't have.
  return { ...d, recipe: RecipeSchema.parse(d.recipe), undo: d.undo.map((r) => RecipeSchema.parse(r)) };
}
let state: State = { recipes: store.list(), draft: savedDraft(), asking: false, stage: null, error: null };
let abort: AbortController | null = null;
const listeners = new Set<() => void>();

function set(change: Partial<State>) {
  state = { ...state, ...change };
  if ('draft' in change) store.setValue(DRAFT, state.draft && JSON.stringify(state.draft));
  listeners.forEach((l) => l());
}
const reload = () => set({ recipes: store.list() });
const subscribe = (l: () => void) => {
  listeners.add(l);
  return () => void listeners.delete(l);
};
export const useLibrary = () => useSyncExternalStore(subscribe, () => state, () => state);

const draftPhotos = (d: Draft | null) => (d ? [...d.attached, ...[d.recipe, ...d.undo].flatMap(photosOf)] : []);
// Only at launch, when nothing can be halfway through using a photo.
for (const name of unusedPhotos(platform.photos.list(), state.recipes, draftPhotos(state.draft))) void platform.photos.remove(name);

export const library = {
  /** Replaces a saved recipe's marks or notes without touching anything else. */
  mark(id: string, change: Partial<Pick<Recipe, 'favourite' | 'wantToTry' | 'notes'>>) {
    const r = store.get(id);
    if (r) store.save({ ...r, ...change });
    reload();
  },
  remove(id: string) {
    store.remove(id);
    if (state.draft?.recipe.id === id) this.discard();
    reload();
  },
  share: () => platform.backup.share(state.recipes),
  async restore() {
    const out = await platform.backup.pickAndRestore(store);
    reload();
    return out;
  },

  start(recipe?: Recipe) {
    abort?.abort();
    set({
      error: null,
      draft: { recipe: recipe ?? emptyRecipe(platform.newId(), Date.now()), isNew: !recipe, revision: 0, earlier: [], message: '', attached: [], reply: null, undo: [] },
    });
  },
  discard() {
    abort?.abort();
    set({ draft: null, error: null });
  },
  openDraft: () => state.draft,
  askDiscard(then?: () => void) {
    const d = state.draft;
    if (!d) return then?.();
    choose('Discard your changes?', d.isNew ? 'This recipe hasn’t been saved.' : 'The saved recipe stays as it was.', [
      { label: 'Discard', danger: true, run: () => { library.discard(); then?.(); } },
    ]);
  },
  edit(change: Partial<Recipe>) {
    if (state.draft && !state.asking) set({ draft: { ...state.draft, recipe: { ...state.draft.recipe, ...change } } });
  },
  compose(change: Partial<Pick<Draft, 'message' | 'attached'>>) {
    if (state.draft) set({ draft: { ...state.draft, ...change } });
  },
  undo() {
    const d = state.draft;
    const last = d?.undo.at(-1);
    if (d && last) set({ draft: { ...d, recipe: last, undo: d.undo.slice(0, -1), revision: d.revision + 1, reply: 'Undone.' } });
  },
  save(): string | null {
    if (!state.draft) return null;
    const r = tidy(state.draft.recipe);
    const now = store.get(r.id);
    // Marks and notes are changed on the recipe page, so the saved ones win.
    store.save({ ...r, title: r.title || 'Untitled recipe', updatedAt: Date.now(), ...(now && { favourite: now.favourite, wantToTry: now.wantToTry, notes: now.notes }) });
    set({ draft: null, error: null, recipes: store.list() });
    return r.id;
  },

  stop: () => abort?.abort(),
  clearError: () => set({ error: null }),
  busy: () => state.asking,
  lastError: () => state.error,

  async ask() {
    const d = state.draft;
    const request = d?.message.trim();
    if (!d || (!request && !d.attached.length)) return;
    await working(async (o, signal) => {
      const recipe = tidy(d.recipe);
      const attached = await Promise.all(d.attached.map(async (name) => ({ name, base64: await platform.photos.base64(name) })));
      const reply = await askClaude(o, { recipe, earlier: d.earlier, request: request ?? '', attached, signal });
      if (!signal.aborted) take(recipe, reply, d.attached, request || 'Made from photos.');
    });
  },

  /** Drafts a recipe from a video, a link, or both. Returns whether the draft was filled in. */
  async fromVideo(uri: string | null, pasted: string): Promise<boolean> {
    const d = state.draft;
    if (!d) return false;
    return working(async (o, signal) => {
      const link = pasted.trim() ? findLink(pasted) : null;
      if (pasted.trim() && !link) throw new Error('That doesn’t look like a link. Copy it again from TikTok, or clear the box.');
      const seconds = uri ? await platform.video.seconds(uri) : 0;
      if (seconds > MAX_SECONDS) throw new Error(`That video is ${clock(seconds)} long. The limit is ${clock(MAX_SECONDS)}, so trim it in Photos first.`);

      let caption: string | null = null;
      if (link && isTikTok(link)) {
        set({ stage: 'Looking up the caption' });
        caption = await tikTokCaption(link, platform.fetch, signal);
      }
      if (link && !uri && !caption) {
        // Keep the link, so that it's there once the video is added.
        throw new Error(`${isTikTok(link) ? 'TikTok didn’t give a caption for that link' : 'Only TikTok captions can be read from a link'}. Save the video to your phone, then add it here too.`);
      }

      const times = uri ? stillTimes(seconds) : [];
      let stills: string[] = [];
      let transcript: Transcript = { status: 'none' };
      if (uri) {
        set({ stage: 'Watching the video' });
        stills = await platform.video.stills(uri, times);
        if (signal.aborted) return false;
        set({ stage: 'Listening to the speech' });
        transcript = await platform.video.transcribe(uri).catch(() => ({ status: 'failed' as const }));
      }
      if (signal.aborted) return false;

      set({ stage: 'Writing the recipe' });
      const recipe = { ...tidy(d.recipe), source: link };
      const reply = await askClaude(o, {
        recipe,
        earlier: [],
        request: 'Write the recipe from this cooking video.',
        attached: stills.map((base64, i) => ({ name: String(i), base64 })),
        video: { times, transcript, caption },
        signal,
      });
      if (!reply.recipe) throw new Error(uri ? reply.reply : `${reply.reply} Save the video to your phone, then add it here too.`);
      const used = photosUsed(reply, times.length);
      const names = uri && used.length ? await platform.video.keepStills(uri, used.map((i) => times[i])) : [];
      if (signal.aborted) return false;
      const attached: string[] = times.map(() => '');
      used.forEach((i, k) => (attached[i] = names[k]));
      const done = take(recipe, reply, attached, 'Made from a cooking video.', uri ? speechNote(transcript) : '');
      if (done && uri) platform.video.discard(uri);
      return done;
    });
  },
};

/** Runs one request to Claude at a time, with its errors and Stop button. */
async function working(run: (o: { apiKey: string; fetch: typeof fetch; baseURL?: string }, signal: AbortSignal) => Promise<boolean | void>): Promise<boolean> {
  if (state.asking) return false;
  const controller = (abort = new AbortController());
  set({ asking: true, error: null });
  try {
    const apiKey = await platform.key.get();
    if (!apiKey) throw new Error('To design recipes with Claude, add your API key in Settings.');
    return !!(await run({ apiKey, fetch: platform.fetch, baseURL: process.env.EXPO_PUBLIC_CLAUDE_URL }, controller.signal));
  } catch (e) {
    if (!controller.signal.aborted) set({ error: e instanceof Error ? e.message : String(e) });
    return false;
  } finally {
    if (abort === controller) {
      abort = null;
      set({ asking: false, stage: null });
    }
  }
}

/** Puts Claude's answer into the draft, unless a different one has been opened since. */
function take(recipe: Recipe, reply: Reply, attached: string[], request: string, note = ''): boolean {
  const current = state.draft;
  if (current?.recipe.id !== recipe.id) return false;
  const out = applyReply(recipe, reply, attached);
  const lost = out.lostPhotos ? ` ${out.lostPhotos === 1 ? 'One photo no longer has a step' : `${out.lostPhotos} photos no longer have a step`}. Tap Undo to get ${out.lostPhotos === 1 ? 'it' : 'them'} back.` : '';
  set({
    draft: {
      ...current,
      recipe: out.recipe,
      revision: current.revision + 1,
      earlier: [...current.earlier, request].slice(-12),
      message: '',
      attached: [],
      reply: reply.reply + note + lost,
      undo: reply.recipe ? [...current.undo, tidy(current.recipe)].slice(-10) : current.undo,
    },
  });
  return true;
}
