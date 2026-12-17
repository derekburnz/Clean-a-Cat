---
name: build-menu-asks
description: Derek's Build menu asks of 2026-12-16 (lock reasons, finish on row, big buttons, arrows): switches, traps
---

Derek 2026-12-16 morning, five asks in a row on the Build (Upgrades) window, one PR from one thread:
- "hotel rooms build just says locked but its not obvious why": switch lockWhy (issue 3308). Locked rows read "Needs Cat Hotel" beside the build's picture. Words in LockWordsRules.needs, set in BuildViewRules.
- "see in build button for hotel takes a long delay": the door prompt had a 0.3 s hold (ExpansionController). Hold is 0 for the menu prompt only, no switch (issue 3346). Lesson: a prompt that only opens a window gets no hold.
- "using an actual arrow", "put the tap to finish on the right of wood counter bar": switch rowFinish (issue 3355). Reading chosen: pill's paw becomes the Pointer arrow picture and the text tick goes. Derek has not confirmed that reading.
- "make the build buttons bigger ... fine across all devices": switch bigBuild (issue 3355), BuildViewRules.bigButton. Tub tab cards (HelperTubTab) not changed.
- "keeps showing arrow pointing to upgrade even tho I started it": switch goStarted (issue 3356).
- "anytime an upgrade is done and ready have a arrow pointing to upgrades menu ... when opened arrow pointing towards complete build": switch readyArrow (issue 3356), needs rowFinish.

Derek likes: a locked thing always says what opens it; arrows that point at the exact button to press and go away once pressed; big obvious action buttons.

Traps:
- GuideArrow is one shared arrow. A second caller must check GuideArrow.pointed() is still its own target before moving or clearing it (GuideController.checkReady), or it steals the tutorial's arrow.
- With spaTiers on (dev) most rows are tier locked, so a gate scene that wants several "Needs" rows sees one.
- Gate pictures draw asset images blank, the arrow included; assert the arrow's holder is Visible instead of looking.
- A full prepush run takes about 40 minutes; never edit files while it runs. Batch asks first, run it once.
- Pictures: shared folder work/3308-lock-why/.
- The first thread hit the Fable limit before pushing anything; its work was lost. A second thread rebuilt all five as PR 3463 (2026-12-16 evening). Lesson: push a branch early on multi-issue work.
- The row's Finish press reuses the pill path (BuildWindow.onFinish to UI.onBuildTrack listeners with ready=true), so no new remote or controller code.
- Cloud tools: rokit is absent; download the pinned rojo, selene, StyLua, luau-lsp zips straight from github.com/<owner>/<repo>/releases/download (gh api to other repos is refused) and put them on PATH. Render gate SVGs with Playwright setContent; goto on the file times out.
