# Nested corners

For any rounded thing inside another rounded thing: a button in a card, a thumbnail in a tile, menu items in a dropdown, the thumb of a segmented control, a button inside an input, a phone capture inside a drawn frame, an embed inside its card. Web and React Native alike.

Giving both the same token is the default every agent reaches for, and it is wrong. A 12px card holding a 12px button with 4px of padding has a 4px gap at the sides and almost 6px at the corner. That swelling gap is what reads as off.

## The rule

Every rounded corner is an arc of a circle. Corners fit when the two arcs share a centre (concentric), so the gap is the same all the way round.

- `R`: the host's radius, at its outside edge. CSS `border-radius` and React Native `borderRadius` both sit there.
- `d`: the distance between the two outside edges, which is the host's border plus the padding.
- `own`: the inner element's radius standing alone, from the tokens.

1. **Share the centre.** `inner = R - d`. A 12 card with 4 padding: 8.
2. **The border counts.** Add a 1px border to that card and it is 12 - 1 - 4 = 7. Leave the border out and the centres drift apart again.
3. **Floor it, then hand back.** Subtraction alone runs out as padding grows (12 - 1 - 11 = 0), and a sharp corner deep inside a soft one stops reading as a pair. Hold the inner radius at `R / 2`. As the edges move further apart, ease back to `own`, fully back at `d = 2R`. From there on the two corners are separate objects.

```
inner = max(R - d, R/2) + (own - R/2) * clamp((d - 1.25R) / 0.75R, 0, 1)
```

| `d` (border + padding), 12 card, own 12 | 4 | 5 | 12 | 15 | 18 | 24+ |
|---|---|---|---|---|---|---|
| inner | 8 | 7 | 6 | 6 | 8 | 12 |

The `R / 2` floor and the `2R` hand-back are the fixed points. The ease starting at 1.25R is my reading of the reference chart, so it is the number to move if a layout asks for it.

- **Siblings in one padded host take the corner value**, even the middle ones: menu items, list rows, segmented options. They match each other, and the corner ones fit.
- **It recurses.** The inner element is the host for whatever sits inside it.
- **A pill host's `R` is half its rendered height**, never the 999px token. A pill inside a pill stays a pill under the same formula.
- **Zero padding** (a full-bleed image at the top of a card): `inner = R - border`, or clip it on the host.

## In code

React Native, or anywhere the numbers are known up front:

```ts
// outer: the host's radius; gap: host border + padding; own: the inner element's radius on its own
export function nestedRadius(outer: number, gap: number, own: number) {
  if (outer === 0) return own;
  const floor = outer / 2;
  const t = Math.min(Math.max((gap - 1.25 * outer) / (0.75 * outer), 0), 1);
  return Math.max(outer - gap, floor) + (own - floor) * t;
}
```

CSS, when the host's numbers live in custom properties. Keep them unitless, because CSS cannot divide a length by a length:

```css
.card { --r: 12; --bw: 1; --pad: 4; border: calc(var(--bw) * 1px) solid var(--line); border-radius: calc(var(--r) * 1px); padding: calc(var(--pad) * 1px); }
.card .inset {
  --own: 12;
  --d: calc(var(--bw) + var(--pad));
  --t: clamp(0, (var(--d) - 1.25 * var(--r)) / (0.75 * var(--r)), 1);
  border-radius: calc((max(var(--r) - var(--d), var(--r) / 2) + (var(--own) - var(--r) / 2) * var(--t)) * 1px);
}
```

Tailwind: work the number out and write it, `rounded-2xl p-1` around `rounded-[12px]`. Both versions above were checked in Chrome against the table *(checked 2026-11)*.

## Check it

On a web page, paste this in the console. It lists every corner off the rule by more than half a pixel, measured from the rendered boxes, so it catches a gap made by margin or a wrapper too:

```js
// Gaps past 1.25x the host radius are skipped: the right value there depends on the element's own token.
const sides = { TopLeft: ['left', 'top'], TopRight: ['right', 'top'], BottomLeft: ['left', 'bottom'], BottomRight: ['right', 'bottom'] };
const radiusAt = (el, corner) => {
  const value = getComputedStyle(el)[`border${corner}Radius`];
  const box = el.getBoundingClientRect();
  return value.includes('%') ? NaN : Math.min(parseFloat(value), box.width / 2, box.height / 2);
};
const offenders = [];
for (const el of document.querySelectorAll('body *')) {
  for (const [corner, [x, y]] of Object.entries(sides)) {
    const actual = radiusAt(el, corner);
    if (!(actual > 0)) continue;
    let host = el.parentElement;
    while (host && !(radiusAt(host, corner) > 0)) host = host.parentElement;
    if (!host) continue;
    const R = radiusAt(host, corner);
    const outer = host.getBoundingClientRect(), inner = el.getBoundingClientRect();
    const gap = Math.min(Math.abs(outer[x] - inner[x]), Math.abs(outer[y] - inner[y]));
    if (gap > 1.25 * R) continue;
    const want = Math.max(R - gap, R / 2);
    if (Math.abs(actual - want) > 0.5) offenders.push({ el, corner, R, gap, actual, want });
  }
}
console.table(offenders.map(({ el, ...rest }) => ({ el: el.className || el.tagName, ...rest })));
```

An empty table is the pass. On a phone there is no DOM: take a screenshot at device scale, zoom a nested corner to 4x, and the gap along the diagonal matches the gap at the sides.
