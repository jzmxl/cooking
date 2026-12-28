# Cookalong: design

Status: approved in chat on 28 Dec 2026 (look B, the cook-along; iPhone app; on-device engine).

## Intent
Save a cooking video from TikTok, give it to the app, and get a neat written recipe you can cook from one step at a time.

## Goals
- Works on the phone: no web API, no account, no cloud AI, no running cost.
- Handles three kinds of video: someone talking, text on screen with music, and a recipe in the caption.
- Look B: dark, amber, one big step per screen, "You need" line, step timers.
- Never invents an amount. Anything unclear is marked "check this" and can be edited.

## Non-goals
- Languages other than English.

## Approaches considered
1. **iPhone app, Apple's built-in speech and text readers, plus our own rules engine (picked).** Free and offline. Rules are less clever than a large model.
2. Web page on Home Assistant. Needs the home server to do speech recognition, so it is slow and needs hardware left on.
3. A language model bundled in the app. Handles rambling better, but it is AI, which was ruled out, and adds gigabytes.

## Parts
- `Engine/` RecipeEngine, a plain Swift package with no Apple-only code, tested on Linux. Takes timed speech, timed screen text and a caption; returns a Recipe.
- `App/` SwiftUI app: `VideoReader` (AVFoundation, Speech, Vision), `Store` (JSON on the phone), screens.
- `.github/workflows/build.yml` tests the engine, runs a made-up video through the real readers, takes screenshots, and releases an unsigned .ipa.

## Rules that matter
- When sources disagree: caption beats screen text, which beats speech. A real disagreement on an amount is flagged.
- Food with no amount is kept and flagged, except things people never measure (salt, pepper, oil for frying, water).
- Steps come from cooking actions in speech, or a method in the caption. With neither, they come from the order text appears on screen, and the recipe says so.
- A range ("10 to 12 minutes") sets the timer to the lower end, so you check early.
- Timers keep running when you change step, and notify you if the app is closed.

## Added 28 Dec 2026 (picked in chat)
- Servings: tap 2, 4 or 6 and every amount changes, in the steps as well. Times stay as the video said. Cups can show as grams, marked "about".
- "Show me this bit": a button on each step that plays that part of the video on a loop. The video is kept with the recipe and can be removed.
- Backup: one file of recipes and pictures, without videos. Restoring adds and never replaces.

## Added 28 Dec 2026: TikTok links (asked for in chat)
- Share a TikTok to Cookalong, or paste its link: the app fetches the video and fills in the caption, ready for "Make the recipe".
- It reads TikTok's ordinary web page from the phone. There's no official way to do this, so TikTok can break it at any time. Saving the video by hand always stays, and every failure points to it.
- The share button hands the link to the app by opening it. If iOS refuses, it copies the link instead. No shared storage, so it signs with any certificate that allows extensions.

## Builder's calls
Name "Cookalong"; iOS 26 or later (the user's phone is on 27) for the newer speech tools, falling back to the older on-device recogniser.
