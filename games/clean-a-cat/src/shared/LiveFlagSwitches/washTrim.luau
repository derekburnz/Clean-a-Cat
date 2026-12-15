--!strict
-- washTrim: (issue 3192, round 5 of the wash loop polish) the last slow bits inside the wash, trimmed. Brush: a stroke
-- takes 1.25 studs of brushing (was 2.5) and a swipe that ends counts, so the bar is full in the 5 or 6 swipes the
-- server counts. Foam: from 85% of the bar it finishes by itself 0.4 s after the rubbing stops. Photo: the camera
-- snaps 0.15 s after it shows and the recap card draws 0.3 s before the print ends (about 1.2 s). Clip: a finger
-- sliding over the claws snips each one it passes; taps work as before. Numbers in Shared/WashTrimRules; read by
-- ScrubController, Spa/BrushParts, WashWaitRules and LoopQuickRules. Client only. Needs barsNeverStick, washNoWait,
-- loopQuick, clawSnip and stepsFinish.
return { default = "off" }
