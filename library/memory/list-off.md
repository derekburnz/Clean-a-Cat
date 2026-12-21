---
name: list-off
description: Roblox player list (Leaderboard panel) off on join, switch listOff (issue 3746, PR 3756)
---
- Derek 2026-12-21 9:36 AM ET, screenshot of Roblox's own "Leaderboard / People" panel top right: "looks super buggy and over other buttons ... move it lower or just make it default to off on join".
- Roblox gives a game no way to move that core panel or start it closed; only SetCoreGuiEnabled(PlayerList, false), which also stops Tab opening it. The game has no leaderstats, so it only showed names; Esc menu still lists people.
- Build: switch listOff (off by default, auto on in dev), client/Controllers/PlayerListController.luau. WashScreenController and UI/CameraMode hide it too and restore what they found. Live needs Derek's word.
