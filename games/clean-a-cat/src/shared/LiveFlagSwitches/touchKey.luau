--!strict
-- touchKey (issue 3742): small prompt pills (smallPrompts) show no keyboard key ("E") on a device with touch and no
-- keyboard, even when Roblox reports the last input as Keyboard. Read by client/Controllers/PromptController.luau.
-- Client only, no remote or save. First session (the box's "Open!" pill), so off by default.
return { default = "off" }
