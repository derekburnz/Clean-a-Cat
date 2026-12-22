--!strict
-- sprayFirst: (issue 3905; Derek, 2026-12-22: "the spray step should come before the bow and its also not obvious its
-- started") the perfume runs once the cat is dry, before the bow, and its bottle waits beside the cat, puffing, until
-- the first press. Read by ScrubController (Shared.SprayFirstRules). Client only: the server still gets the bow, then
-- the photo.
return { default = "off" }
