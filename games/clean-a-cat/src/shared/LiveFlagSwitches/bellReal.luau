--!strict
-- bellReal (issue 3052, QA pass 3046): the bell on a long build's pill ("Tell me when it's done", pillBell) shows only
-- where the server can really send the build finished message: NotifyService found a build_done message id for this
-- experience and the Open Cloud key, and says so in the ReplicatedStorage attribute NotifyBuildReady
-- (NotifyRules.canSendBuild, NotifyRules.bellOffered, read in Controllers/BuildWindowController). Live had the bell
-- with no string and no key, so a player said yes to Roblox's prompt and no message ever came. Off: the bell shows
-- as before. Its go-live line is docs/growth/go-live/bellReal.md.
return { default = "off" }
