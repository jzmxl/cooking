# Recipe from a video: design

Status: approved 2026-12-28

**Why:** turn a TikTok cooking video into a recipe with ingredients and ordered steps.

**What:** a "From a video" button on an empty new recipe.
- **Upload (main route):** pick a saved video or screen recording. The phone takes 4 to 30 evenly spaced stills and turns speech into text on the device. Claude gets the stills, the transcript and any caption, and drafts the recipe. Each step can use a matching still as its photo.
- **Link:** read the caption through TikTok's official oEmbed lookup and keep the link on the recipe. If there is no caption, or it doesn't hold the recipe, ask for the saved video.

**Rules**
- Amounts Claude estimates end in "(estimated)". Nothing is invented from a caption that lacks the recipe.
- The result is an ordinary draft: editable, undoable, saved only on Save.
- The video never leaves the phone and isn't kept. If speech can't be read on the device, say so and use the pictures.
- Videos are limited to 5 minutes.

**Approaches:** (1) stills and on-device speech, with official link lookup: picked. (2) Downloading from links: unofficial, breaks often, against TikTok's rules. (3) A server that processes videos: would send videos off the phone and need running.

**Checking:** automated tests for links, still times, the request and photo matching. Reading a real video file runs on the simulator. Speech recognition needs a real iPhone.
