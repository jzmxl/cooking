# Cookalong

An iPhone app that turns a saved cooking video into a recipe you can follow one step at a time. Everything happens on the phone.

- `Engine/` works out the recipe from what was said, shown and written. Plain Swift, tested with `swift test`.
- `App/` is the iPhone app. It reads videos with Apple's built-in speech and text readers.
- `Tools/` makes the test videos.

Every push to `main` builds an unsigned `Cookalong.ipa` and puts it under Releases.
