--!strict
-- washNoWait: cuts the wash's dead waits (issue 3126, Derek 2026-12-15): the Blow Dryer sits 1 s instead of 2.5 s, the
-- photo camera snaps by itself 0.4 s after it comes up (a tap first still works, Suds too), the cat leaves as the
-- print ends and the recap card shows at most 1 s after the print. Numbers in shared/WashWaitRules; read by
-- client/Controllers/ScrubController, client/UI/Recap and client/Effects/PhotoFx (press). Client only: the server
-- still pays the photo no sooner than SpaRules.MIN_VISIT_SECONDS. Touches the first session's wash (Suds).
return { default = "off" }
