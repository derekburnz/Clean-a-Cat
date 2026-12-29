--!strict
-- buildBright (issue 5181, Derek 2026-12-29: "change the build menu coloring also"): the Build window's rows, tabs and
-- Spa Level card in strong colours, each piece where it was. Orange: can be bought now. Blue: not enough coins yet.
-- Yellow: being built or ready. Teal: done, and the Spa Level. A locked row keeps its dark look. Read by
-- UI/BuildWindow (Bright) and UI/BuildSide (bright). Client only.
return { default = "off" }
