--!strict
-- dailyCards: (issue 4749, Derek 2026-12-27: "make our daily rewards similar to this format (without the buttons for
-- days that overlap/go outside of the box") the Daily page as seven bright cards in two rows, days 1 to 4 over 5, 6
-- and a day 7 two cards wide on a neon grid. Each has light rays behind a big picture, its words on top and, inside its
-- foot, Claimed, Claim, the time left or "Day N". Read by UI/CheckinCard (the layout), UI/DailyCards (a card) and
-- CheckinService (the attribute CheckinNextAt, for the time left). Needs checkinCard; takes the place of checkinBig
-- while on. No save, remote or reward change.
return { default = "off" }
