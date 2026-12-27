--!strict
-- leaveWhere: (issue 4763; Derek 2026-12-27: "track how many players actually leave when outside of spa (that way we
-- can see if it was actually needed)") the custom event leave_where, one as each player leaves: where they stood
-- (their own spa, their hotel, just outside it, another spa, the town), how long they had been far from their spa, and
-- the session minutes. shared/LeaveWhereRules.luau, server/Services/LeaveWhereService.luau. Analytics only. Off: the
-- server looks at nothing and sends nothing.
return { default = "off" }
