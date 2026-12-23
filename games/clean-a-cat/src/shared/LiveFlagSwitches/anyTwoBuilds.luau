--!strict
-- anyTwoBuilds: (issue 4049; pass copy: "A second builder builds 2 at once") with the Second Builder pass any two
-- builds run at once, also two tubs or two decor builds. Before, the pass ran one station build plus one room build,
-- so a second tub or decor build still said "Wait for the ... to finish". The second build of a kind runs in a third
-- slot of the save's builds, "extra" (BuildRules.EXTRA), which this code reads and finishes whatever the switch says,
-- so turning it off loses no build; a server from before it parks that slot (saveKeep). Server decides
-- (BuildRules.canStart). Off by default; never on live without the owner's word.
return { default = "off" }
