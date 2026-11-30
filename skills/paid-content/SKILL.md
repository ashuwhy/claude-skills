---
name: paid-content
description: Serving paid video, documents and poster images to signed-in buyers - streaming layout, in-browser encoding, signed links, per-reader document pages, and cost limits on a free hosting plan. Use when adding lesson video or downloadable files behind an entitlement, or when playback stalls or hosting cost climbs.
---

# Paid content: video, documents, posters

Defaults with their reasons. Hosting plans and browser support move; check a limit against the current plan page before designing around it. *(checked 2026-11)* marks the volatile ones.

## Video

**Store segments as HLS in object storage, behind a small edge worker that checks a signed link.** The worker holds the signing secret; nothing public lists the files.

- **A watch link is signed after reading the row with the caller's token**, so row-level security decides who may watch. A link signed from a service-role read hands the video to anyone who can call the function. A request names exactly one video selector; reject two.
- **Free-plan workers bill a request per segment** *(checked 2026-11: 100k a day)*. Cost is requests, not bytes. An autoplaying hero video looped on every visit eats the day's budget, so a marketing hero stays on a video host that charges nothing per view. Hover previews buffer little (a dozen seconds), because most visitors scroll on.
- **Encode in the uploader's browser.** Server transcoding is paid and slow; a modern laptop cuts a file in seconds when it only has to repackage.
  - Copy the stream untouched if it is H.264, at most 1080p, at most 31 fps, under about 3 Mbps, with keyframes no more than 10s apart. Anything else re-encodes once at its own size up to 1080p, 30 fps, keyframe every 6s (a chunk can only start on a keyframe, so long gaps make long chunks).
  - fMP4 chunks, not MPEG-TS: TS padding added roughly half again to the audio and an eighth to the video.
  - One rendition means a slow phone can stall; know that before promising smooth playback.
- **Try the JS HLS player before native playback**, and use native only where the browser has no Media Source (iPhone). A browser answering "maybe" to HLS can still play badly, and its own player ignores the buffer limits you set. Cap the buffer around 90s so a paused tab stops fetching.
- **A long-lived upload link must never overwrite a published video.** A finished upload answers 409.
- **Object-storage bindings do not cross accounts.** If the worker and the bucket live in different accounts, use the S3-compatible API. Rolling that token, or the signing secret, in one place breaks playback until every holder has the new one; change both in one sitting.

Done when: a signed-out request gets nothing, a buyer's link plays on the cheapest phone, and the request count per view is known.

## Documents

Never hand out the original PDF. Render pages to images on the server, per reader.

- **Stamp each page with the reader's identity** (a name or a number the buyer would not want leaked) so a screenshot traces back. Serve pages from a gated route; the mobile screen blocks screen capture (`FLAG_SECURE` on Android).
- **Fail the page when the stamp cannot be drawn.** A missing font file makes the canvas library's font registration return null instead of throwing; the pages then went out unstamped and nothing said so.
- **Cap the work.** List at most about 200 pages. A page taller than about four widths is shrunk to fit (a 1 by 14400 pt page asked for a 23-million-pixel canvas). Rendering takes about a second and a half a page, so the function's time limit sets the longest document you can serve, and the plan's cap is the real number.
- **Links inside the PDF are lost** when pages become images. Add tap zones afterwards from the PDF's link annotations, shipped as a manifest beside the pages. That is a JS-only change on the app.
- **Anything under the web app's `public/` folder is world-readable**, even when the page that uses it is gated. Private files live outside it and are served after the check (see `nextjs-web`).

## Posters

A poster is the first thing a buyer sees and the thing a CDN caches hardest. Give each one a versioned path and a year-long immutable cache header; to change it, upload a new name and repoint the row (see `mobile-performance`, Images). Show the content mid-use, at the real aspect ratio, so the card does not jump when it loads.
