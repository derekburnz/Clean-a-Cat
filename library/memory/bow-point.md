---
name: bow-point
description: Wash minigame batch issue 3736, PR 3749: bow glow, dryer and perfume sides, rinse, foam turn, photo beat
---
- Derek 2026-12-21 9:25 to 10:12 AM ET on dev, one issue 3736, one PR 3749, all off switches: bowPoint, toolSides, dryBadge, dryShake, rinseSnap, foamTurn, photoBeat.
- Bow: Studio check (main e6fcb18, dev's 962 switches, iPhone 13) found bowRim's yellow copy stood loose under Workspace, so WashScreenController hid parts more than KEEP 4.5 studs from the tub; the table bow sits 4.2 to 4.7 out, so only a blob showed (Derek's picture: "super buggy"). bowPoint drops the rim and lets bowTableSeen's Highlight (bowShow fill) show, which Studio showed drawing; arrow 46 px, 0.35 studs higher. Hints were on.
- Photo: Studio timing: card covered the print 1.08 s after the tap (washFinal lead, 0.84 s print, card at print end). Tutorial or Suds tapped before the server's MIN_VISIT_SECONDS 15: tub empty, show-how ring kept tapping the camera spot up to 9 s (ShowHow only clears on stage change). photoBeat: print 1.4 s, ShowHow.setStage("photo") in snap, stand-in loses PH_PhotoTapOutline, server pays tutorial or mascot photos after 5 s (SpaRules.askPhoto/photo beat arg). Touches the first session.
- Traps: Studio MCP screen_capture never draws AlwaysOnTop BillboardGuis; use a real window grab. Client-made wash pieces go in the wash folder or get WashScreenRules.OWN_ATTRIBUTE or the wash screen may hide them.
- toolSides: ToolSideRules.side by press offset along camera right, 15% dead band. dryBadge: WashMeter dry look uses ShopBuildDryer. dryShake: dryDone uses shakeOff. rinseSnap: nearest puff pops after 0.1 s every time. foamTurn: lather turns 3 quarters, FoamCoat.reveal ranks the camera-facing side first.
