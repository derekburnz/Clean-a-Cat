--!strict
-- quitWhen: (issue 5114) the custom event quit_when, once as a player leaves their first session: the last onboarding
-- step, the minutes band and what they were doing. shared/QuitWhenRules.luau, sent by
-- server/Services/LeaveTrackService.luau. Analytics only: fixed words, no name or id. Needs leaveTrack and
-- cleanFunnels. Off: sends nothing.
return { default = "off" }
