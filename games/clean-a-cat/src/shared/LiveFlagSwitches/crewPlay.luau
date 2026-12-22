--!strict
-- crewPlay: (issue 3907) pets out on an expedition are seen in the Cat Hotel playroom: they walk between its play
-- spots and do each spot's activity until their run is done, then wait in the lobby until the player collects. Read by
-- CrewPlayRules, HotelService and Effects/LaunchFx. Needs hotelExpeditions and hotelPlay (best with hotelPath and
-- hotelLife). Looks only: runs, pay, odds and saves are unchanged.
return { default = "off" }
