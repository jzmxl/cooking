# Recipe Book

An iPhone app for designing recipes with Claude, adding a photo to each step, and finding them again later. Recipes and photos stay on the phone.

## Install it

1. On GitHub, open **Actions → Build IPA**, pick the newest green run, and download **RecipeBook-ipa** at the bottom. Unzip it to get `RecipeBook.ipa`.
2. Connect the iPhone to a computer with [Sideloadly](https://sideloadly.io) or [AltStore](https://altstore.io), and install the IPA with your Apple ID.
3. On the iPhone, trust your Apple ID under **Settings → General → VPN & Device Management**. If asked, also turn on **Settings → Privacy & Security → Developer Mode**.

With a free Apple ID, the app stops opening after 7 days until you install it again. Install over the top with the same Apple ID and **don't delete the app first**: deleting it deletes your recipes. Save a backup from the app's Settings now and then.

## Turn on Claude

Create an API key in the [Claude Console](https://platform.claude.com/settings/keys) and paste it into the app's Settings. It's billed by use, separately from a Claude subscription. Anthropic keeps requests to the model it uses for 30 days. Everything else works without a key.

## Make a recipe from a TikTok

Tap **New recipe → From a video**. In TikTok, use **Share → Save video** (or a screen recording) and choose that video. Paste the link too if you want it kept on the recipe. A link alone works only when TikTok gives out a caption that holds the whole recipe. Speech is turned into text on the phone, in the phone's own language; the video itself isn't sent anywhere.

## Work on it

```sh
npm install
npm test
npm run typecheck
npm run web                 # preview in a browser; nothing is saved there
```

To preview the Claude part without a key, run `node test/fake-claude.mjs` and start the preview with `EXPO_PUBLIC_CLAUDE_URL=http://localhost:8787`.

`src/core` is the logic, `src/platform` is everything that touches the phone, and `src/app` holds the screens. To build a new IPA, raise `version` in `app.json` and push. Never change `bundleIdentifier`: the phone would treat it as a different app.
