import { z } from 'zod';

export const StepSchema = z.object({ text: z.string(), photo: z.string().nullable() });
export const RecipeSchema = z.object({
  id: z.string().min(1),
  title: z.string(),
  description: z.string(),
  servings: z.number().positive(),
  ingredients: z.array(z.string()),
  steps: z.array(StepSchema),
  tags: z.array(z.string()),
  notes: z.string(),
  cover: z.string().nullable(),
  /** A link to where it came from. Older recipes don't have one. */
  source: z.string().nullable().default(null),
  favourite: z.boolean(),
  wantToTry: z.boolean(),
  createdAt: z.number(),
  updatedAt: z.number(),
});
export type Step = z.infer<typeof StepSchema>;
export type Recipe = z.infer<typeof RecipeSchema>;
export type Filter = 'all' | 'favourites' | 'try';

export function emptyRecipe(id: string, now: number): Recipe {
  return {
    id, title: '', description: '', servings: 2, ingredients: [], steps: [], tags: [], notes: '',
    cover: null, source: null, favourite: false, wantToTry: false, createdAt: now, updatedAt: now,
  };
}

/** The chosen cover, or else the last step photo (usually the finished dish). */
export function coverOf(r: Recipe): string | null {
  return r.cover ?? r.steps.filter((s) => s.photo).at(-1)?.photo ?? null;
}

export function photosOf(r: Recipe): string[] {
  return [...new Set([r.cover, ...r.steps.map((s) => s.photo)].filter((p): p is string => !!p))];
}

/** Trims text and drops blank lines. A step with a photo but no words is kept. */
export function tidy(r: Recipe): Recipe {
  const lines = (a: string[]) => a.map((s) => s.trim()).filter(Boolean);
  return {
    ...r,
    title: r.title.trim(),
    description: r.description.trim(),
    notes: r.notes.trim(),
    ingredients: lines(r.ingredients),
    tags: [...new Set(lines(r.tags).map((t) => t.toLowerCase()))],
    steps: r.steps.map((s) => ({ ...s, text: s.text.trim() })).filter((s) => s.text || s.photo),
  };
}

const fold = (s: string) => s.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();

/** Every word must appear in the title, ingredients or tags. Title matches come first. */
export function search(recipes: Recipe[], query: string, filter: Filter): Recipe[] {
  const words = fold(query).split(/\s+/).filter(Boolean);
  const inTitle = (r: Recipe) => words.every((w) => fold(r.title).includes(w));
  return recipes
    .filter((r) => filter === 'all' || (filter === 'favourites' ? r.favourite : r.wantToTry))
    .filter((r) => {
      const text = fold([r.title, ...r.ingredients, ...r.tags].join('\n'));
      return words.every((w) => text.includes(w));
    })
    .sort((a, b) => (words.length ? Number(inTitle(b)) - Number(inTitle(a)) : 0) || b.updatedAt - a.updatedAt);
}
