--!strict
-- holdPauses: waiting cats do not leave because of the game's own pauses (issue 3165, Sync's timing run round 3,
-- 2026-12-15: with holdWhileWashing on, cats still left in long washes, while the recap was up and at join). The
-- washPause hold also covers the phases between washes (HeartRules.phase): the recap with the washed cat still in the
-- tub, Next cat until the take, the carry to the tub, and join until the first take. Each holds at most
-- HeartRules.PAUSE_MAX (45 s) from the action that began it, JOIN_MAX (60 s) at join, so an idle player still sees
-- the line move. During a wash the idle rule is PAUSE_IDLE (30 s, was 20), and a press on a wash button counts as
-- wash input (client ScrubController, ReportWashBusy). Read by server/Services/SpaService (tickHearts). Needs
-- washPause. No save change.
return { default = "off" }
