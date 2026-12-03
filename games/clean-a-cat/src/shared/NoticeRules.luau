--!strict
-- NoticeRules: which notice bubbles are sent (switch quietNotices, issue 1590).
--
-- Derek, 2026-12-03: "remove the bubble popups for doing a lot of actions like starting building just adds bloat".
-- The rule (Design-Agent, issue 1590): a notice goes when it only confirms what the player just did and can already
-- see (a build started, a tool bought, a helper hired, a pet fused). A notice stays when it tells the player something
-- they would otherwise miss: a refusal, something that happened off screen, or a reward with no other sign.
-- The server marks the first kind by sending it with NetService.done instead of NetService.notice.
-- Pure, so tests/specs/NoticeRules.spec.luau covers it.

local NoticeRules = {}

NoticeRules.FLAG = "quietNotices"

-- Whether a notice is sent. `done`: it only confirms what the player just did. `quiet`: the switch is on.
function NoticeRules.sent(done: boolean, quiet: boolean): boolean
	return not (done and quiet)
end

return table.freeze(NoticeRules)
