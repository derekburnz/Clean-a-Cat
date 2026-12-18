--!strict
-- pickHold: (issue 3503, Derek 2026-12-17) a tap on a waiting cat's face on the recap (recapPick) walks the player to
-- that cat and picks it up, then stops: no walk on to the tub. Next cat keeps its walk. Client only: PickHoldRules,
-- CarryController. Needs recapPick, nextCatCarry and customerCarry. Off: the face's fetch walks on to the tub as before.
return { default = "off" }
