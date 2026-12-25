--!strict
-- firstTakeBig: the arrow to a new player's very first customer cat is big and plain (issue 4602, Derek 2026-12-25:
-- "make that first arrow more obvious"). Until the save has taken its first cat, a big yellow arrow bounces over the
-- cat on the counter with "Take the cat" over it, from the moment the cat is out of its crate. Within a few steps the
-- finger on the Take button takes over. It does not need doorLead. Needs firstPointer, takeSat and arrowClear. Client
-- only: Controllers/FirstTakeController, Shared/FirstTakeRules.
return { default = "off" }
