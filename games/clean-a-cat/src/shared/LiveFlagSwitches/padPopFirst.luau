--!strict
-- padPopFirst: issue 5131: on a controller a reward card over an open window keeps A for itself: the window behind takes no selection
-- while the card is up, and "Press to close" shows A (UI/RewardPop, GamepadNav.hold). Needs padGaps and padKeep. Client only. First session.
return { default = "off" }
