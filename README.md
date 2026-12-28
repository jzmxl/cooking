# Cookalong

An iPhone app that turns a saved cooking video into a recipe you can follow one step at a time. Share a TikTok to it, or add a video you've saved. Everything happens on the phone; the internet is used only to fetch a TikTok link.

Fetching links relies on TikTok's web page, which can change without notice. If it stops working, save the video and add it from Photos.

- `Engine/` works out the recipe from what was said, shown and written. Plain Swift, tested with `swift test`.
- `App/` is the iPhone app. It reads videos with Apple's built-in speech and text readers.
- `Tools/` makes the test videos.

Every push to `main` builds an unsigned `Cookalong.ipa` and puts it under Releases.
