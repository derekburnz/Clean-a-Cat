--!strict
-- treatsSnappy: claiming at the 7 day treats board on the spa wall answers at once (issue 3871). Derek, 2026-12-22:
-- "little lag when claiming 7 day reward from posted in spa". The board waited for the server, then built all seven
-- cards again. Now the tapped day shows taken in the same frame (pending, dropped after
-- TreatsBoardRules.PENDING_SECONDS if the server never lists it) and only a card that changed is drawn again
-- (client/Controllers/TreatsBoardController). Client only; the server still decides and pays.
return { default = "off" }
