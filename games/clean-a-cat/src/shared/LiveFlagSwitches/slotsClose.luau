--!strict
-- slotsClose (issue 4146; Derek 2026-12-23: "bars on right for pet slots should not have so much white space gaps
-- invbetween"): on a tablet or a PC the Pets window's slot bars (You and the helpers) keep their own small gap from
-- the top, and the bars themselves grow a little into the room under them (UI/PetsWindow, shared/PetEvenRules).
-- Off: roomFill spreads that room between the bars.
return { default = "off" }
