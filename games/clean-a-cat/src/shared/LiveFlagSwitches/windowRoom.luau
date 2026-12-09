--!strict
-- windowRoom (issue 2483): on the smallest phones a window whose card still runs past the bottom of the screen at the
-- smallest scale takes the rows that do not fit off its list, which then scrolls, so the whole card stays on screen.
-- With it on, Build's tabs also drop their words (pictures only, the chosen tab keeps its word) when the words do not
-- fit across the window. Read by client/UI/Window.luau and client/UI/BuildWindow.luau. Client only, no remote or save.
return { default = "off" }
