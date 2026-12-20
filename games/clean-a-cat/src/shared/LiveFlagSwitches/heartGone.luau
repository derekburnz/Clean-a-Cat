--!strict
-- heartGone: no stray heart on a cat's face while washing (issue 3675). Derek on dev, 2026-12-20: "random heart on
-- cats faces when washing". Two things drew one: the fussy cat moment's heart (switch fussyCat) and a hidden heart
-- mark laid where the first mud patch was, often the face (switch hiddenMarks). With this switch the fussy moment
-- never starts, and a hidden mark lies on the cat's flank toward the camera, never the head or a hat, with no floating
-- icon when it cannot lie on the body (FussyRules, HiddenMarkRules, client/Controllers/FussyCatController and
-- HiddenMarkController). Client only: the server's mark roll, pay and the Index are the same.
return { default = "off" }
