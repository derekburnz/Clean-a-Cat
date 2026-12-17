---
name: event-intro
description: Event Booth intro scene on first bells (issue 3393, bellIntro, PR 3409): design, limits
---
- Derek 2026-12-16 10:02 AM ET: winter event gacha and bells not obvious. Wants a short context scene the first time a player gets bells, after the main tutorial, showing the Snow Globe at the Event Booth; Skip bottom right that fills like a loading bar; players who don't want it can skip, never stuck.
- Built (PR 3409, switch bellIntro, off): server BellService sets Player attribute BellIntro when owed (opening done, bells held, no save.bellsIntro); remote BellIntroSeen marks it seen at scene start. Client BellIntroController (ControlHold, own camera move, not WashCamera because washScene blurs past the tub) and UI/BellIntroCard (bell and Snow Globe lines, Skip with fill bar). Rules in shared/BellIntroRules. Gate scene BellIntro run at all 18 gated sizes.
- Left: not seen on dev or a controller; booth camera side is guessed from the player's side; the builder cutscene (#3329) had no merged camera code to reuse. Loading screen Skip pieces were copied, not shared (padKey and skipDisc are local to LoadingScreen).
- Trap: the prepush stylua is at /root/.cache/cleanacat-tools/stylua-2.1.0/stylua, not on PATH.
