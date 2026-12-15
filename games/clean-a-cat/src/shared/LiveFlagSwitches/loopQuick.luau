--!strict
-- loopQuick: (issue 3183, round 4 of the wash loop polish) the loop's two last waits, cut. Next cat (nextCatCarry):
-- the fetch asks the take on the way, 6 studs from the seat, and walks back the moment the cat is in the arms
-- (Controllers/CarryController, Shared/LoopQuickRules). Photo (washNoWait): the print ticks out in 0.6 s, the cat
-- leaves as the flash fades and the recap card draws as the print ends (Shared/WashWaitRules, UI/Recap,
-- Effects/PhotoFx). Client only. Off: as before.
return { default = "off" }
