---
name: mobile-web
description: How a website behaves in a phone's own browser - taps iOS drops, buttons that move under a finger, browser bars that fold, fixed layers and canvases, safe areas in an installed web app, sound that starts on a tap, and how to prove a touch fault on a real phone. Use when building or debugging any site on iPhone Safari or Android Chrome, when a tap is lost or lands on the wrong thing, when a scroll effect never finishes, or when a page is right on a desktop and wrong on a phone.
---

# Websites on a real phone

Desktop Chrome at phone width shows the layout. It showed none of the tap faults below.

Each rule says where it was seen: **phone** is real taps on an iPhone (iOS 27.4) or a Pixel (Chrome), Dec 2026; **simulator** and **desktop** are weaker; **untried** means built and tested in code only. No mark means it came up in the work and was not measured. Browsers change, so try an old rule again before building round it, and fix this file.

React Native: [mobile-performance](../mobile-performance/SKILL.md). Looks: [web-taste](../web-taste/SKILL.md).

## Taps iOS drops

iOS treats a tap as a hover first. If something pressable becomes visible between touchstart and the end of its mousemove, it takes the tap for a hover and sends no click. The button looks dead, with no error.

- **Nothing pressable enters from hidden.** Hidden is opacity exactly 0, `visibility: hidden`, `display: none`, or a width or height of 0. Start at `opacity: .001`, and at 1px by 1px if it grows. From 0 every tap was lost, from .001 every one worked; .001 at 0 by 0 px was still lost. *(phone)*
- **The thing that appears is rarely the thing tapped.** A menu row, a pill or a page's links fading in elsewhere cost the close button its tap. Look at everything that enters within about 300 ms of a likely tap. Only the first frame off 0 matters, not the length of the fade. *(phone)*
- **What counts**: a link, button or input, or a wrapper holding one. Plain words do not, nor does an `img` fading by itself. An image inside a fading wrapper does, through its long-press menu; `-webkit-touch-callout: none` takes it out. *(phone)*
- **A shut panel** is `opacity: .001` plus `inert`, so it takes no tap and no focus while hidden.
- **A big scroll jump inside a tap loses it.** `scrollTo` over 400 px or more lost every tap, 200 px or less lost none; between the two was not tried. *(phone)*
- **So a page swap waits for a finger that is down**: new links mounting and the jump to the top both land inside quick taps *(phone)*. Hold the swap until that tap's click, or 100 ms after a lift with no click (clicks came 2 to 47 ms after the lift), with a hard cap so a resting finger cannot block it. With the hold 11 of 11 taps worked, where 16 of 16 had been lost. A finger that lands during the mount itself can't be held, since the page hears it only afterwards. It is lost if the page also jumps to its top there, 6 of 6; the same mount without the jump lost none of 17. A shorter mount makes it rarer and does not cure it. *(phone)*
- **What can't be held is pressed late.** Over a page change, remember the control a finger came down on. If it lifts within 10 px and no click has come 100 ms later, send that control `new MouseEvent('click', { bubbles: true, cancelable: true, detail: 1 })`; without `cancelable` a router link loads the page anew. A real click on any control drops it, or two presses go. A click on bare page does not drop it: that is what a button leaves when it slides from under the finger. Of 12 taps on the live site, 11 got no click on their control and were pressed once, and the one that did was left alone. *(phone)*

Keep a test that reads the stylesheet and fails on any pressable thing entering from 0. It comes back with the next animation.

## Buttons that move

- **A button that slides as another opens gets the wrong click.** The click goes to what is under the finger at the end. About half the quick taps on a menu button opened its neighbour. *(phone)*
- Best is a control that keeps its place. If it must move, judge the press by where things stood when the finger came down, and let the newcomer take a pointer only once it is fully open. Keyboard clicks (`detail === 0`) always count. Of 8 early taps none set it off, though 3 of their clicks landed on it, and 3 of 3 worked once it was open. *(phone)*
- **A quick second tap on a moving list** goes to the item drawn under the finger, not to where it will settle. *(phone)*
- **A tap acts on the click, never on touchstart**, or every scroll that begins there sets it off.

## Bars, heights and scroll

- **Check every full-height layout twice, with the browser's bars out and folded.** `svh` is the short screen, `lvh` the tall one; `innerHeight` changes between them mid-scroll.
- **A last section of `100svh` never reaches the top once the bars fold**, because the page ends `lvh - svh` above it. Anything driven by scroll ends at `min(its top, max scroll)`, or it stops just short: ours stood at .89 and waited for .9. *(phone)*
- **A fixed layer trails the page by a frame or two under a finger.** What must ride with the words is drawn in the page, on its own canvas if need be. *(simulator: 14 px off before, 0 after)*
- **Safari shifts every fixed box while a page is pulled past its end.** Never compare a box read now with one saved at rest; read both in the same frame. *(the fix held on a phone)*
- **A scroll smoother drives the wheel only.** Writing `scrollTop` during a finger's momentum sends an iPhone page back to the top.
- **In Chrome `overscroll-behavior: contain` holds a finger even on a box that has nothing to scroll.** A sheet stayed put when the finger came down on a list inside it. A box that does not scroll by itself gets `overflow: clip`, which makes it no scroller. *(the fix held on a phone)*
- **Colour `html` as well as `body`**, or the rubber band and the folding bar show white.
- **Leave pinch zoom on**: no `maximum-scale`, no `user-scalable=no`.

## Installed to the home screen

*(all simulator)*

- With `viewport-fit=cover` the page runs under the clock. Every top row, overlays too, adds `env(safe-area-inset-top)`, and `100svh` is shorter by that inset.
- The inset can arrive 100 to 200 ms after the first layout, and the window can grow later still, neither with a `resize`. Put the inset in an element's padding and watch that element with a ResizeObserver.

## Sound and video on a tap

- **Safari plays only what starts inside the tap.** A player that loads on the tap is ready too late. Load it on the visit's first touch, and when a play is refused show "off" so the next tap plays instead of pausing.
- **A click made by script does not start the music as the tab's first play**, even 100 ms after a real lift with the player loaded: refused 5 of 5, where a real click played 2 of 2. The next real tap played, 2 of 2, so show "off" and leave it there. *(phone, YouTube's player)*
- **touchstart does not unlock audio, the lift does.** Call `resume()` on every touchend, click and key until the context says `running`: about 0.1 s after the touch began. *(phone)*
- **iOS pauses media as the tab hides, up to 240 ms before `visibilitychange`.** A pause that close to a hide is the system's, so play again on return. One that stands for a second in a visible tab is the visitor's (media key, headphones), so show it as paused. *(phone: the timing, and a media key sent by the cable, 1 of 1 each way; headphones: untried)*
- **After a return iOS can take the play and never start it.** `play()` is kept, "playing" fires, YouTube says buffering (3) and its clock stands still; 21 s later it loads anew, is refused, and no script frees it. So a song still buffering 1 s after the tab is back gets `pauseVideo()` and `playVideo()`, looked at again each second, up to 8 times. On the live site 8 of 8 returns played, 6 of them had hung, with sound 1.1 to 1.3 s after the return. Asking a second later is no cure: away 19 s it still hung. *(phone, YouTube's player)*
- **Chrome's `AudioContext` constructor can block the first press for 100 to 300 ms.** Make it with `sinkId: { type: 'none' }`, then `setSinkId('')`. *(desktop)*

## The press itself

Do only what the first frame needs inside the click. Mounting the heavy part of an overlay a frame later halved the click's work, and no frame was missed for it. A WebGL context goes later too. *(desktop, CPU slowed 4x)*

**A fade to 0 with `fill: 'forwards'` stays at 0 until it is cancelled.** A sheet and a message box shown again later came up empty, with their content there and taking taps. Cancel the animations of a thing when it is put away. *(desktop, every time in Chromium and WebKit; the fix held on a phone)*

## Proving a touch fault

1. **Reproduce it with real touches on the real phone before writing a fix.** Emulated touch and the simulator pass taps that a phone drops, and a cause found by reading the code alone turned out wrong.
2. **Log the whole tap**: touchstart, touchend, mousemove, click with its target, what became visible in between, `scrollY`, `innerHeight`. No click after a mousemove points at something appearing; no mousemove at all, at a scroll jump or a page swap.
3. **Change one thing live on the page and tap again**, several times each way: the suspect at 0, then at .001. One round proves nothing, and two causes can sit in the same tap.
4. **Time the second tap.** Most of these need a tap 20 to 250 ms after the last, which a careful tester never makes and a visitor does.
5. After the release, the same taps on the live site.

With iPhone Mirroring as the hand *(phone)*:

- The phone's own screen is dark, and the page still says `visible`. It draws no frame unless the mirror's window is in front on the Mac (1 in 10 s, against 62 a second), and a reload hangs until it is. So count frames before believing a round.
- Touches go through the mirror's window. Those sent by the cable do not land while it runs; opening an app by the cable does.
- The mirror hides the on-screen keyboard. Consumer key `0x1AE`, sent by the cable, toggles it, and it is needed again at every return to a field.
- Check that the right tab is in front before each tap, and that nobody is typing on the Mac: their keys would go to the phone.

Done when: the lost tap was seen lost on a phone, the same tap works after the fix, and both bar states were looked at.
