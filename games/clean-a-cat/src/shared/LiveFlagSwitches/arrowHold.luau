--!strict
-- arrowHold (issue 4300; Derek 2026-12-24: "arrow for expiditions is flashing in and out buggy", "same with autofill
-- arrow"): the yellow arrow (UI/GuideArrow) knows which guide holds it, so a goal's guide that is waiting under another
-- window no longer clears the arrow of the expedition lesson or of Equip Best several times a second. Rules:
-- ArrowHoldRules. Client only. Off: any guide moves or clears the arrow, as before.
return { default = "off" }
