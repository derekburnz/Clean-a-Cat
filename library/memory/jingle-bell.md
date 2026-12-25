---
name: jingle-bell
description: Tiny gold ball floating in the spa was Jingle's bell (issue 4305, PR 4314)
---
- Derek 2026-12-24: "issue random tiny floating gold sphere in spa" (seen on live 116). Cause, read from the code and matched to his picture: WinterFx's bell swing wrote a saved world place back while the pet walked on, so the bell was left behind and drifted more with each ring.
- Fix: WinterFx.swingBell writes from the pet's pivot now times the bell's rest place on him. Check on dev: walk with Jingle for a minute.
- Trap: PetGait rewrites only the Head, Tail and Leg joints. Any other pet part an effect moves (Prop, Prop2, bell) must be written from the pet's pivot, never from a saved world CFrame.
- Trap: specs have no CFrame; plain numbers that multiply can stand in for frames (WinterFx.spec).
- The bell's walking sound is issue 4303, a separate PR.
