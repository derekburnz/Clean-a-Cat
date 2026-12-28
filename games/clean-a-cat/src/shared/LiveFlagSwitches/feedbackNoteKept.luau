--!strict
-- feedbackNoteKept: Send feedback never loses typed text without a trace (FeedbackService, FeedbackRules.read, issue
-- 4710, Derek 2026-12-25). Roblox's text filter is asked up to three times when it fails or answers nothing, a text
-- that still cannot be kept leaves its reason on the entry (noteLost: empty, error or hidden, never the text), and a
-- player who leaves meanwhile, or a server that closes, no longer costs the entry. Off: one try, no reason, as before.
return { default = "off" }
