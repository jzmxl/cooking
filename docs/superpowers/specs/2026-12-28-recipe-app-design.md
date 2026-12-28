# Recipe app: design

Status: awaiting approval

## Intent
A personal iPhone recipe book. Work out a recipe with Claude inside the app,
attach photos to the steps, save it, and find it again by searching.
Delivered as an IPA the owner sideloads.

## Decided by the owner
- Designing with Claude happens inside the app.
- An actual installed app, delivered as an IPA; not a web page.
- Steps can carry photos; saved recipes are searchable.

## Goals
- **Home:** photo cards. Search matches title, ingredients and tags.
  Filters for favourites and "want to try".
- **New recipe:** describe an idea, add photos, or both. Claude drafts title,
  servings, ingredients, steps and tags. Ask for changes in plain words, edit
  by hand, or write from scratch. Nothing is saved until Save.
- **Step photos:** one optional photo per step, from camera or library.
- **Recipe page:** ingredients scale with servings; steps with photos; notes.
- **Cooking view:** one step at a time, large text, screen stays awake.
- **Backup:** export all recipes and photos to one file; restore from it.
  Restore adds to the library and never silently overwrites a recipe.

## Non-goals
Meal planning, shopping lists, sharing, accounts, cloud sync, generated
images, an App Store release, Android.

## Anti-goals
- Losing recipes: an app update must keep existing data.
- Requiring Claude or a connection to read, search, write or edit recipes.

## Constraints
- Sideloading with a free Apple ID needs a refresh every 7 days; a paid
  developer account extends that to a year. The bundle identifier must stay
  fixed so that updates install over the old app and keep its data.
- A Claude subscription cannot be used; the app needs an Anthropic API key,
  billed by use. It is entered in Settings, held in the iOS Keychain, and
  never put in the repository, the IPA or a backup.
- IPAs can only be built on macOS, so GitHub Actions builds an unsigned one
  and the sideloading tool signs it.

## Approaches
1. **React Native with Expo (proposed):** real native app, good camera, photo
   and storage support; most logic can be tested without a Mac. Larger
   download.
2. **Native SwiftUI:** smallest and smoothest, but it can only be compiled on
   the macOS builder, making each check slow.
3. **Wrapped web page:** quickest, but less app-like and clumsier with photos.

The owner has not objected to 1; approving this document picks it.

## Builder's calls
- TypeScript; recipes in SQLite, photos as files in the app's documents
  folder, resized on import.
- Claude replies in a fixed recipe structure that is validated before display.
  Photos are sent to Claude only when the owner attaches them to a request.
- Without a key, or offline, drafting explains why it is unavailable. A failed
  request keeps the current draft and offers a retry.
- An unsaved draft survives the app closing.
- Quantities without a number ("a pinch") are left alone when scaling.

## Checking it
Automated tests cover search, scaling, backup and restore, storage upgrades
and handling of Claude's replies. The macOS build starts the app in an iPhone
simulator to confirm that it opens. Camera, Keychain and sideloading need a
check on the owner's phone.
