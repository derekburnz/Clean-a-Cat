--!strict
-- notifyReal: (issue 3052, follow-up to bellReal) every other offer of a notification shows only where the server can
-- send the message it promises (the ReplicatedStorage attribute NotifyBuildReady, set by NotifyService): Suds's
-- notification ask (NotifyAskRules.offered, decided in NotifyAskService; the event and daily news wording is never
-- offered since nothing sends those yet) and the old Builds board's bell (BuildBoardController). Live had the ask with
-- no notification string and no key. Off: both show as before.
return { default = "off" }
