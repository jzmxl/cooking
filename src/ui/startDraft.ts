import { router } from 'expo-router';
import { Recipe } from '../core/recipe';
import { choose } from './kit';
import { library } from './library';

/** Opens the editor, checking first if that would throw away a different unsaved draft. */
export function startDraft(recipe?: Recipe) {
  const open = library.openDraft();
  const begin = () => {
    library.start(recipe);
    router.push('/draft');
  };
  if (!open) return begin();
  if (recipe && open.recipe.id === recipe.id) return router.push('/draft');
  choose('You have an unsaved recipe', open.recipe.title || 'New recipe', [
    { label: 'Continue with it', run: () => router.push('/draft') },
    { label: 'Discard it and start again', danger: true, run: begin },
  ]);
}
