import { PhotoFiles, RestoreResult } from '../core/backup';
import { Recipe } from '../core/recipe';
import { Store } from '../core/store';

export interface Platform {
  openStore(): Store;
  photos: PhotoFiles & {
    list(): string[];
    uri(name: string): string;
    base64(name: string): Promise<string>;
    /** Shrinks an image and keeps a copy; returns its name. */
    keep(uri: string): Promise<string>;
    /** Returns the names of the kept photos; empty if the person backed out. */
    pick(from: 'camera' | 'library', many: boolean): Promise<string[]>;
  };
  key: { get(): Promise<string | null>; set(value: string | null): Promise<void> };
  backup: {
    share(recipes: Recipe[]): Promise<{ missingPhotos: number }>;
    /** Null if the person backed out. */
    pickAndRestore(store: Store): Promise<RestoreResult | null>;
  };
  fetch: typeof fetch;
  newId(): string;
}
