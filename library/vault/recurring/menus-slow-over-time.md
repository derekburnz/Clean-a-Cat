---
name: menus-slow-over-time
description: Menus get slower the longer the game runs, from things a redraw leaves behind
tags: [vault, recurring, ui, motion-fx]
areas: [ui, motion-fx, gameplay]
match: ["laggy overtime", "laggy over time", "more laggy", "gets laggy", "slower over time", "lag builds up"]
---
# Menus that slow down over a long session

**Area:** ui, motion-fx

**Keeps happening:** A window or HUD piece is drawn again from new data and the old pieces are destroyed, but something made for them stays behind and piles up with every redraw. Roblox drops a destroyed instance's own connections, not the ones it made on a parent, the camera or a service, so a handler connected on the box that stays lives on and runs on every later change of that box. The same with an endless tween that is never cancelled, a layout added to a frame whose clear only destroys what draws, and a `while layer.Visible do task.wait(n)` loop started on every open that a quick reopen never ends. One open shows nothing; an hour of play does.

**Seen:** Issue 3433 (PR 3452, leakQuests: the Quests columns gained a layout per redraw; Pets, Index and Build were never probed). Derek 2026-12-16 "lots of the menus seem to get more laggy overtime so look into that" (issue 4031): on main 8 of 11 leak check cases grew, 18 connections per Index open, 6 endless tweens per Shop open, one more tick loop per quick Cat Hotel reopen.

**Check:** A change to how a window, the HUD or a shared UI helper opens, closes or redraws passes `node leakcheck.mjs --quick` (tools/cloudcheck; in `prepush.sh` and on every PR). A connection made on another instance's signal is disconnected on your piece's `Destroying`; an endless tween is cancelled the same way; a loop per open carries a count so only the newest runs. A new window that redraws from data gets a case in `leakcheck.luau`. The same check caps what one open or redraw may build (issue 4273): a window over its cap in `leakcheck.luau` builds less, or the PR says why the cap goes up. Its sister for the join is `node freezecheck.mjs` (issue 4542): slow devices stood still for over 15 seconds while the menus were built and followed in one go (issue 4514), so no single frame of a join may do more than its cap `MOST`.

**Who checks:** Author; Review-QA (fail). Scripted: `tools/cloudcheck/leakcheck.mjs`.

**Why it matters:** Long sessions are the players we most want to keep, and they are the ones who feel it.

Back to [checks](../checks.md) · [vault home](../README.md)
