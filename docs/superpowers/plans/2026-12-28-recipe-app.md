# Recipe App Implementation Plan

**Goal:** An iPhone recipe book with Claude drafting, step photos, search and backup, delivered as an unsigned IPA.
**Architecture:** Pure logic in `src/core` (tested in Node), device access behind `src/platform` (with an in-memory web version for previews), screens in `src/app` (Expo Router).
**Tech stack:** Expo SDK 58, TypeScript, expo-sqlite, Anthropic SDK, zod, node:test.
**Spec:** `docs/superpowers/specs/2026-12-28-recipe-app-design.md`

## Decisions
- An ingredient is one line of text ("200 g chicken"); scaling reads the amounts at display time.
- Recipes are JSON rows in SQLite, versioned with `PRAGMA user_version`. Photos are immutable files with unique names; one is deleted only when nothing refers to it.
- Every Claude request is self-contained: current draft, earlier requests, new request, newly attached photos. Reply: `{reply, recipe | null}`. Each step says which old step it came from, so photos follow their step, and may claim an attached photo.
- Backup is a plain uncompressed ZIP (`recipes.json` + `photos/`), written and read piece by piece.
- Restore: same recipe is skipped; a differing one is added as a copy.
- An IPA is built when `app.json` changes (that is where the version lives), or by hand.

## Review focus
1. Claude reorders or drops steps: photos stay with the right step; dropped ones are reported and undo brings them back.
2. Odd amounts ("1 1/2", "½", "2-3", "1 x 400g tin", "00 flour", "a pinch"): scale correctly or stay untouched.
3. Damaged or wrong backup file: clear message, nothing changed.
4. Request fails midway, or is refused or cut short: draft unchanged, retry possible.
5. App closes mid-edit: the draft is back on reopening.

## Tasks
- [x] 1. `core/recipe.ts` search and filters; `core/scale.ts`. Tests: `recipe`, `scale`.
- [x] 2. `core/store.ts` SQLite store and upgrades. Test: `store` on node:sqlite.
- [x] 3. `core/zip.ts`, `core/backup.ts`. Test: `backup`, plus a check with `unzip`.
- [x] 4. `core/claude.ts`. Test: `claude` against a local fake server.
- [x] 5. `platform/`, screens; checked in a browser with screenshots.
- [ ] 6. CI: tests on Linux; on macOS a simulator self-test of storage, photos, backup and the Claude connection, then the IPA.
