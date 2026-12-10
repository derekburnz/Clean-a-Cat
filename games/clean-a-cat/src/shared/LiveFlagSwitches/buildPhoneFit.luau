--!strict
-- buildPhoneFit (issue 2734): the Upgrade (Build) window on phones. On a short screen the spa tier bar scrolls with
-- the list instead of standing over the tabs, so two or more build rows show on a 667 x 375 phone, and with the tabs
-- the list is as tall as the room on every tab, so the window keeps one height and its tab row stays under the finger.
-- Read by client/UI/BuildWindow.luau. Client only, no remote or save.
return { default = "off" }
