--!strict
-- phoneFill: (issue 3239, from the all menus pass, issue 3223; Derek 2026-12-15: "the menus are off centred and not
-- using the entire screen still", and his rule of 2026-12-09 that menus use more of the phone screen) on a phone the
-- eleven windows that sat small in the middle (Crate shelf, Town map, Plus, Rename, Feedback, Helper look, Who's
-- next, Play gifts, Snow Globe, Gift, Starter pack) take most of the free screen: a wider card, and where there is
-- room above and below the whole window is drawn larger, words and buttons alike. The Town map shows its places as
-- big buttons beside the map, Feedback's four choices stand in one row, and a Crate shelf with one or two crates has
-- wider cards. Tablets, desktops and consoles keep today's sizes. Client only: PhoneFillRules, UI/Window, UI/Kit and
-- those windows' modules. Needs windowFit. Who's next and the Starter pack show in a first session. Off: nothing changes.
return { default = "off" }
