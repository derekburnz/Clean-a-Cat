--!strict
-- oneGuide: (issue 3228, the last item of the wash loop polish, docs/playtests/2026-12-16-wash-loop-final.md) one
-- guide at a time in the opening, and no popup over an open window. Where the "Take the cat" finger guides
-- (washShowHow and firstPointer) the "Bring the cat to the tub" card no longer shows by itself: it came 4.3 s after
-- "Open the spa!", over the finger, and closed itself unread. A reward popup that waits for the player to stand free
-- (popsWait: "You got a crate!") also waits while a window is open, so it never lands over the Shop and takes the
-- tap meant for its X. First session change. Client only: OneGuideRules, BubbleController, UI/init. The popup part
-- needs popsWait. Off: nothing changes.
return { default = "off" }
