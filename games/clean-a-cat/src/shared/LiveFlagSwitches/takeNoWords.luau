--!strict
-- takeNoWords: no "Take the Epic cat" or "Take the cat" words by the big first arrow or the finger at the Take button
-- (issue 5133, Derek 2026-12-29: "the text is bugging all over when walking its also not even needed since we have the
-- arrow"). The arrow, the finger and the button stay as they are. Client only: Controllers/FirstTakeController,
-- UI/HUD/ShowHow. With it on, takeWordsClear has nothing left to place.
return { default = "off" }
