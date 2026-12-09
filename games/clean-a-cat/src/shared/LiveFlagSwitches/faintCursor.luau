--!strict
-- faintCursor (issue 2590): during a wash the mouse cursor stays as a faint, half see-through arrow next to the held
-- tool instead of vanishing (client/Spa/FaintCursor.luau, read by client/Spa/ToolOnCat.luau), and the game window
-- losing or getting back focus always gives the plain cursor back (that part is a bug fix on washTool alone). Needs washTool. Its go-live line is
-- docs/growth/go-live/faintCursor.md.
return { default = "off" }
