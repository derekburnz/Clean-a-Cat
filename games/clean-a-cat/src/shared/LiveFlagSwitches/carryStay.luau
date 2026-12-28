--!strict
-- carryStay: a player with a customer's cat in their arms can't walk out of their own walk-in spa. The glass doors stay
-- shut for them, one short line says "Put the cat in the tub first!" and the floor arrow leads to the tub (CarryStayRules,
-- CarryStayController; issue 4701). With no cat in the arms, and for visitors, the doors work as before.
return { default = "off" }
