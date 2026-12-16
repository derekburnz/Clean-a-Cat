--!strict
-- indexQuick (issue 3284, Derek 2026-12-16: "a bit of lag when opening index"): the Index opens without drawing its
-- cards several times over. The tabbed Index (UI/IndexTabs) draws once at the end of the frame however many setters
-- asked, keeps a one list whose cards have not changed, and draws a fresh one list a block a frame; the old Cat Index
-- (UI/CatIndex) is not drawn while it is shut. Client only, nothing saved.
return { default = "off" }
