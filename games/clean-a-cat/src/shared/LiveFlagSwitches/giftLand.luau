--!strict
-- giftLand: the town gift roll lands smoothly like the pet roll (issue 3810): in from still and out to a stop right
-- on the prize's middle (no stop off centre then slide back), a slow frame never jumps it, and a tap runs it fast
-- instead of jumping. Read by client/UI/TownGiftRoll (CrateFlowRules.at). Client only. Never on live without
-- Derek's word.
return { default = "off" }
