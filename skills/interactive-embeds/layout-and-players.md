# Layout and hosting players

## Fit any window

A fixed letterboxed stage was rejected, and so was a separate composition per size. Both leave dead bands on phones and wide monitors.

- **One scale, one stage.** `s = min(W / baseW, H / baseH)` scales type and controls. The stage is the window divided by `s`, never smaller than the base size, so the plot takes whatever room is spare.
- **The absolutely positioned stage needs the body as its containing block**, or touch Chrome zooms the page out before the first paint.
- **Canvas backing store = stage px x s x DPR**, DPR capped at 3. Pointer position is `(client - rect) / s`.
- **One type scale in stage px**, shared by every item: axis labels, control text, headline. Controls are large, with a hit area larger than the drawn control, so the smallest real hit stays near 43 px.
- **A row that does not fit wraps. Type never shrinks.** A control panel never scrolls.

## Readouts and axes

- Fixed line count, no wrapping, no vertical centring: centred readouts made the controls jump as values changed length.
- Axis labels: choose the stride from the widest label, drop edge labels in pairs, draw labels on top of the plot with a halo, refit the axes to the data, bisect to find poles.

## Hosting in a page

- **Expand inside the tap** that asked for it, and lock landscape where the browser allows it. iPhone Safari has no element fullscreen, so use a fixed layer, rotated in portrait.
- In the page, an embed framed inside a card's padding takes a concentric radius: card radius minus border minus padding, never under half the card radius ([nested-corners](../web-taste/nested-corners.md)).
- Drop the card's radius, border and shadow in fullscreen. Size controls with container units, not viewport units.
- **One close button, bottom-left**, a circle about 30 stage units, 44 px hit area. The embed moves its title aside for it. Floating it over content and a 56 px side rail were both rejected.

## Testing a third-party player

- Serve on `localhost`; YouTube plays nothing on `127.0.0.1`.
- Never test a first play with `--autoplay-policy=no-user-gesture-required`: it hides the refusal a visitor gets. What Safari needs is in [mobile-web](../mobile-web/SKILL.md).

## Hosting in an app

- The WebView loads from the canonical web host with the user's bearer token (see `nextjs-web`, gated static assets).
- On Android, show it as an overlay in the activity window, not a `Modal` (see `app-design`).
- Retry on a load error, an HTTP error and a killed renderer. A WebView whose process was reclaimed otherwise stays blank.
