--!strict
-- levelSnappy: Level up in the Helpers window answers at once (issue 4012). Derek, 2026-12-22: "minor lag when clicking
-- levelup on a helper". The row waited for the server, then one level up drew every row again three or four times, each
-- with a new 3D copy of every helper. Now the tap shows the new level in the same frame (pending, dropped after
-- HelperViewRules.PENDING_SECONDS if the server never gives it) and only what changed is drawn again
-- (client/UI/HelpersWindow freshen, client/Controllers/HelpersController). Client only; the server still decides and
-- takes the coins.
return { default = "off" }
