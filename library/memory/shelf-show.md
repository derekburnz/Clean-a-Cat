---
name: shelf-show
description: Crates window blank for a second on open (issue 3722, shelfShow, PR 3731): cause, fix
---
- Derek 2026-12-21 9:15 AM ET: "crates not just shows this for a second fix that", screenshot of the Crates window empty under its band.
- Cause: shelfReady's body cover (Motion.coverBody, up to 0.6 s + 0.16 s fade) showed on EVERY open, because CrateShelf.refresh rebuilt the whole shelf on each open, so every ImageLabel was new and IsLoaded false. Lesson: a full-body cover while pictures load reads as a blank window; Derek dislikes that more than pop-in.
- Fix, switch shelfShow (client only): no cover; refresh keeps the cards between opens (builtKey: set() count, layer size, scale, textSizeFit, MoreBelow); fadeInCold fades only still-loading pictures in (0.6 s max). shelfReady's preload while Pets is open stays.
- Go live together with shelfReady. Gate has no IsLoaded, so needs Derek's eye on dev.
- PR 3731 merged 2026-12-21 10:32 AM ET. Not yet seen on dev.
