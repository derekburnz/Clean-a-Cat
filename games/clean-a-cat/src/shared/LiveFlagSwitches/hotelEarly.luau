--!strict
-- hotelEarly: the Cat Hotel can be built at Spa Level 2, with no Third Tub first (issue 4000, Derek 2026-12-22: "make
-- cat hotel unlock able to be done at tier 2"). In the Build list its row leads the Spa Level 2 section and the hotel
-- rooms wait in that section, not at the top of the list. Price, time and the Garden do not change. Read by
-- BuildLineRules, BuildRules and BuildViewRules, server and client. Needs spaTiers, buildLines, catHotel and
-- expansionDoor; the row order needs buildStepOrder. Nothing saved: a hotel started with it on stays when it goes off.
return { default = "off" }
