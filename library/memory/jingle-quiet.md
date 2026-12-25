---
name: jingle-quiet
description: Jingle pet's walking bell sound off (issue 4303, PR 4311), why
---
- Derek 2026-12-24 10:01 AM ET: "random bell noises when going back to spa that happened a couple times"; 10:03 AM: "I think its jingle when he walks", "turn that off".
- Cause: Effects/WinterFx stepPets played collarJingle flat (no place, full volume) every 3.5 studs for ANY player's Jingle within 40 studs. Sound call removed, no switch (winterFx also runs snow, lights and the earned bells jingle). The bell part still swings; its floating gold ball was another thread's fix in swing().
- Lesson: a sound from a pet or another player needs a place in the world (options.at), or it reads as random.
- If bell noises come up again: the other bell is the earned bells jingle (WinterFx, same file). It rings when the wash pays, while the "+N" chip waits for the recap to close (bellWait), so it can also seem to have no reason.
