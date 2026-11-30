# Android quirks and web parity

## Android quirks that read as design bugs

- A `Modal` is its own window: hiding system bars never reaches it, and safe areas inside need their own provider. Render fullscreen video or web content as an overlay in the activity window. With one overlay slot, only its owner may clear it, or a player unmounting wipes another screen's overlay.
- Turning fullscreen: hold the overlay until the screen is upright, use fixed top and bottom padding, and capture side insets at the tap, or the controls jump when real insets arrive.
- A `flex-1` child in a content-sized row collapses. Let it stretch.
- A close button over embedded content takes `position: absolute` in the style prop of the wrapper when the touchable splits style from class. A class-only `absolute` left it in flow and shrank the WebView by the button's height.
- Blur on an overlay button works on iOS only.
- A rail snaps so a card sits on the gutter, not against the screen edge.
- An icon-font glyph centred by its area (a play triangle) looks off-centre. Nudge it by a few percent of its size, judged on a screenshot at device scale.

## One product on app and web

- One icon family on both, each destination its own icon. Import icons from their own files: the bundler does not tree-shake an icon set's barrel.
- One badge component (one height, type, inset, solid fill) and one progress bar, with the same radius and the same 16:9 poster shown whole. One content width across tabs, and skeletons that change width with the page they stand in for.
- An item the user owns shows progress, never its price. An owned item with nothing in it yet says content is on the way, never "0 / 1"; an unowned empty one stays hidden (see Copy).
