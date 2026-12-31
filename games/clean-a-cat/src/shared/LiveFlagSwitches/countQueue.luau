--!strict
-- countQueue: (issue 5415) the server's counts for Roblox wait in one queue that stays under Roblox's limit, funnel
-- steps first, and four events nobody reads are no longer sent. shared/CountQueueRules.luau, server/Services/Telemetry.
-- Analytics only, no player sees a change. Off: each count is sent at once, as before.
return { default = "off" }
