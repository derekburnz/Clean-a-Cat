--!strict
-- rinseRest: (issue 5210) in the rinse a held finger that is off the cat but still beside him sprays the foam nearest to
-- where it points, so the bar no longer stands still when he turns away from under a resting finger. Read by
-- Controllers/ScrubController (rinseBeside). Needs washMeter and rinseSlow. Client only.
return { default = "off" }
