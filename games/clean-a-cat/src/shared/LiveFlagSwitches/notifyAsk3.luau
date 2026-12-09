--!strict
-- notifyAsk3: (issue 2299, Derek 2026-12-08) Suds's one notification ask comes only after the first session's tutorial
-- is done and 3 minutes into the session, worded for the events and the daily come back message with a bell on its
-- button; still a bubble (not a window) in the ask queue, once a save, only where Roblox would prompt, and only a tap
-- opens Roblox's prompt. Works alone or with notifyAsk; turning it off puts back notifyAsk's 1:45 ask. NotifyAskRules,
-- NotifyAskService, NotifyAskController, SudsBubble. First session change, so off by default.
return { default = "off" }
