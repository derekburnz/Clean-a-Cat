--!strict
-- builderMove (issue 3725; Derek, 2026-12-21: "i finished the tubs and not the hotel but hes still working on tubs"):
-- with two builds running, when the one the builder works at finishes his round ends (site cleared, he walks off) and
-- a new round starts at the build still running. Client: Effects/BuilderRounds (itemOf, check). Off by default; never
-- on live without the owner's word.
return { default = "off" }
