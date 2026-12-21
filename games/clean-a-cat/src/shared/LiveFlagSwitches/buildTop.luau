--!strict
-- buildTop: (issue 3764, Derek 2026-12-21: "if not many ugprades left bring them to the top no need for so much blank
-- space") the Build window's rows sit at the top of their list, under the tabs, and are not spread over its room
-- (roomFill's RoomFill.spread with its top option; UI/BuildWindow, UI/RoomFill); client only; off by default
return { default = "off" }
