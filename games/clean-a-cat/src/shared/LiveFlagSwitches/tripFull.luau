--!strict
-- tripFull (issue 5195; Derek 2026-12-29: "if someone clicks on an expidition when both are in use don't even bring them
-- into the select cats menu just say full"): with both crews out, a tap on an expedition card says "Full" on the card for
-- a moment and the pick pets page stays shut. Needs expeditionBoard. Client only (ExpeditionBoardRules.full,
-- UI/ExpeditionBoard). Off: the page opens and only its Send button says that the expeditions are full.
return { default = "off" }
