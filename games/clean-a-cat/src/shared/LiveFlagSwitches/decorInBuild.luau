--!strict
-- decorInBuild: (issue 3940, with buildTabs) the Build window has no Decor section: its rows are in Buildings, in the
-- list's own order. Derek 2026-12-22: "maybe add the decor section into buildings its too plain to have its own
-- section". Client only (BuildTabRules, UI/BuildWindow); off by default
return { default = "off" }
