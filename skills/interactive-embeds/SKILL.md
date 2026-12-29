---
name: interactive-embeds
description: Embedding interactive HTML or canvas content in a web page and an app - self-hosting someone else's, building your own, sizing it to any window, and checking it by eye. Use when adding a simulation, widget or tool that runs in an iframe or WebView.
---

# Interactive embeds

Two cases share one pipeline: a third-party interactive you self-host, and one you build as a single HTML file. Layout and checking are the same for both; [layout-and-players.md](layout-and-players.md) holds them.

## Source

- **Reuse before building.** Build only what no existing library covers. Check the licence for self-hosting and modification before anything else, and record the source and version for each item.
- **Self-host pinned versions, never embed the live page.** Embedded pages were uncacheable on every open and sent analytics about the users to a third party. Pinning also means an upstream change cannot break a lesson overnight.
- **Strip every tracker and fail the build if one is left.** Look for analytics beacons, tag managers, update checks and outbound menu links. Then load each build in headless Chrome and confirm zero external requests. A tracker can hide under a different library name, so grep for hosts, not names.
- **A CDN may refuse the default Python user agent.** Send a normal browser UA when downloading.
- **Patching minified bundles with regexes: anchor at the start of an identifier.** A pattern like `[\w$]+` over a multi-megabyte base64 run goes quadratic and the script hangs.
- **Some privacy browsers add noise to canvas readback**, and some old builds hang at their splash because a measurement never settles (text bounds went infinite). Guard the readback, and load every build twice in tests: clean, and with injected `getImageData` noise.

## Your own

- **One self-contained HTML file**: fonts inlined, nothing fetched at runtime. When inlining script into HTML, escape `</script` and use a function replacer, since a string replacement interprets `$` sequences in the code.
- **The file name carries a content hash**, and a registry lists the files. The registry hides an entry whose file is missing, and a test fails on any build file the registry does not list.
- **Keep the old hashed file while installed apps bundle a manifest that names it.** Delete it only after the update that drops it is the minimum version in use.
- **Poster first, file on Start.** The interactive is 2 to 5 MB; the card shows a poster and loads the file on the first tap. A poster is a frame mid-use at the stage's own ratio, never the menu.

## Safari and canvas

- **No canvas over 16.7 megapixels**; an export for a 6K screen comes out blank. Cap the pixels and scale.
- **A one-channel JPEG painted once uploads to WebGL wrong on iOS**, as solid blocks. Set `UNPACK_COLORSPACE_CONVERSION_WEBGL` to `NONE` so the file is decoded again.
- **Do not count on `ctx.filter`, or on an SVG filter over a cross-origin iframe**: Safari lacked the first; for the second Chrome skipped the filter and WebKit drew nothing. Tint with blend layers on top.
- **Setting the same `src` after an image error does not ask again.** Remove the attribute first.
- **iOS may drop a hidden page's canvas.** Draw again on `visibilitychange`.

## Truth

A simulation is teaching material; a wrong number is worse than none.

- **Shown quantities are measured from the model**: areas from coordinates, theory curves computed, never fitted by eye. Say which values are a model's rate and which a sourced constant.
- **Keep the maths in a pure module with tests.**
- **Integration step size changes the physics.** A quarter of the step read 20% low; a sixteenth was right. Rewind to the contact point on collisions.
- **Words match numbers**: no "shift -0.75 left"; one real minus sign (U+2212); factors read as 1 or more.

## Checking

Automated probes (layout shift, overflow, NaN) all passed on items I then rejected by eye. Look at each one at 812x365 and 752x390 on touch, at 1280x720 and 1920x1080, inside the real web player and the app frame, beside the reference it is meant to match. Write down what was looked at.

Done when: zero external requests, tests pass with and without canvas noise, and each size above has been looked at, not only measured.
