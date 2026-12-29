# Checking a page

## Across sections

- **One column edge.** Measure the x of every `h2` and every list end at 1440; they match. Sibling blocks share alignment and the see-all pattern, one action has one label and casing, small caps share one letter spacing, a signature line appears once.
- **Decoration** uses one pen width and one size system, full ink, at least 25px clear of copy, sized to the free margin. One ground colour, and no second fixed layer showing on overscroll.
- **A poster for an interactive item shows it mid-use**, never its menu screen.
- **Hover never moves or zooms the card under the cursor.**
- **Check the in-between sizes**: 800 with an icon rail (labels truncate), 893 to 1023, 1280x720 and 1366x768 (seam art crosses captions), clipped chip rows.
- **Tailwind arbitrary `calc()` without spaces around operators generates nothing**, silently.

## Measure it

A taste claim is a guess until it has a number from the rendered page:

- **Contrast** after texture is on: 4.5:1 body, 3:1 large text and buttons. Print the ratios beside the palette.
- **Printed and lit share** for dark or character-drawn frames. Cut the frame into width/160 square cells; a cell is printed when its brightest pixel clears the ground by about 14 luma, lit past about 90. Black-pixel share is the wrong metric. A picture with no copy (an intro, a hero image) wants roughly 25% printed and 10% lit, which is where the dark reference I liked sat. A page of words can sit near 5%, because the copy is what is lit.
- **Texture strength**: marks about 8 luma over the ground read as felt, not seen. Grain is separate: a floor near 3 sd on the ground, rising toward 8 on lit areas. Check at real strength and at 5x boosted, so the pattern can be judged at all.
- **Frame cost**: GPU and JS ms per frame at 1080, 4K and ultrawide, p50 and p95, against the 16.7ms budget. Look at the machine's load first, and let the old and new builds take turns for several rounds: one pair read 49 against 57, six closer rounds 41.7 against 42.5.
- **Nested corners**: the console audit in [nested-corners.md](nested-corners.md) on the rendered page, at desktop and phone. An empty table.
- **Tell count** from the table above. Zero.

These thresholds came from one dark site's research; treat them as starting points and re-derive them against the references for a new look. Report benchmark and live-site numbers separately.
