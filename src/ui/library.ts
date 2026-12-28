import { useSyncExternalStore } from 'react';
import { applyReply, askClaude } from '../core/claude';
import { emptyRecipe, photosOf, Recipe, tidy } from '../core/recipe';
import { unusedPhotos } from '../core/store';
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
  error: string | null;
}

const DRAFT = 'draft';
const store = platform.openStore();
const saved = store.getValue(DRAFT);
let state: State = { recipes: store.list(), draft: saved ? JSON.parse(saved) : null, asking: false, error: null };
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
  async ask() {
    const d = state.draft;
    if (!d || state.asking) return;
    const request = d.message.trim();
    if (!request && !d.attached.length) return;
    const controller = (abort = new AbortController());
    set({ asking: true, error: null });
    try {
      const apiKey = await platform.key.get();
      if (!apiKey) throw new Error('To design recipes with Claude, add your API key in Settings.');
      const recipe = tidy(d.recipe);
      const attached = await Promise.all(d.attached.map(async (name) => ({ name, base64: await platform.photos.base64(name) })));
      const reply = await askClaude({ apiKey, fetch: platform.fetch, baseURL: process.env.EXPO_PUBLIC_CLAUDE_URL }, recipe, d.earlier, request, attached, controller.signal);
      const current = state.draft;
      if (controller.signal.aborted || current?.recipe.id !== recipe.id) return;
      const out = applyReply(recipe, reply, d.attached);
      const lost = out.lostPhotos ? ` ${out.lostPhotos === 1 ? 'One photo no longer has a step' : `${out.lostPhotos} photos no longer have a step`}. Tap Undo to get ${out.lostPhotos === 1 ? 'it' : 'them'} back.` : '';
      set({
        draft: {
          ...current,
          recipe: out.recipe,
          revision: current.revision + 1,
          earlier: [...d.earlier, request || 'Made from photos.'].slice(-12),
          message: '',
          attached: [],
          reply: reply.reply + lost,
          undo: reply.recipe ? [...d.undo, recipe].slice(-10) : d.undo,
        },
      });
    } catch (e) {
      if (!controller.signal.aborted) set({ error: e instanceof Error ? e.message : String(e) });
    } finally {
      if (abort === controller) {
        abort = null;
        set({ asking: false });
      }
    }
  },
};
