---
name: crew-play
description: Expedition pets play in the Cat Hotel until their run is done (issue 3907, crewPlay)
---
- Derek 2026-12-22: "also pets in expiditions should appear inside the cat hotel doing activities until their run is done".
- Built (switch crewPlay, needs hotelExpeditions and hotelPlay): shared/CrewPlayRules turns each crew pet into a guest row (key = 100 + pet id, never a saved stay); HotelService draws them with the room guests on the same play spots, walks and activities. Redraw only when CrewPlayRules.mark changes (crew leaves, time up, collected).
- Thread's pick, not Derek's: a finished crew waits on the lobby check-out spots until Collect. Those spots sit 0.15 above the floor since the cushions went (issue 3721), so WAIT_DROP lowers them.
- Limits: no crew pets in the small hotels (no play spots); 16 animated guests per device (HotelStroll.MAX_LIFE), shared by all hotels in view.
- Method: a service can be run in the cloud with world-shim.luau, stub sibling services through a custom require, and task.spawn loops stepped as coroutines; HotelService with the real playroom model ran 600 s this way in seconds.
- Not seen in Studio or on dev when written.
