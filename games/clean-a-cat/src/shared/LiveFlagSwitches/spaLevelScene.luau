--!strict
-- spaLevelScene (issue 3425; Derek, 2026-12-16): when a Spa Level up (SpaTier2, SpaTier3) finishes, the camera goes out
-- to the street in front of the spa and the whole front upgrades: a front the new level replaces lifts away, the new
-- level's show pieces drop in with dust, then a warm outline, sparkles up the front and a burst over the roof. Client
-- only: Effects/BuildScene. Needs spaTiers. Off by default; never on live without the owner's word.
return { default = "off" }
