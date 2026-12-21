---
name: favourite-squish
description: Why the favourite pop-up shows a squished game picture (issue 3792)
---

- Derek 2026-12-21: favourite pop-up game picture looks squished. Issue 3792 (research, closed).
- The pop-up is Roblox's PromptSetFavorite (GiftController.favourite, PlaceId as Asset), not our UI. Roblox fills its square tile with the place asset thumbnail, which on live is the FIRST 16:9 store thumbnail (420x236), stretched to a square.
- Live icon is already a clean square 512x512 and is not used by the prompt. Dev has no store thumbnails, so dev falls back to the icon and looks fine (don't test this on dev).
- No code fix, no new icon helps. Only lever: which thumbnail is first in Creator Hub. Check thumbnails via Claude in Chrome (thumbnails.roblox.com is blocked in the cloud and on the PC VM).
