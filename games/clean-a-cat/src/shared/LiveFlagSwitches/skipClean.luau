--!strict
-- skipClean (issue 3285; Derek, 2026-12-16: "the skip button in the loading screen looks bad"): the quick loading
-- screen's Skip (switch loadingScreen, issue 2719) as a small white pill with a pink rim and lip, the word in berry
-- ink and a pink disc with two white arrows, on a tap pad taller than the pill. While a gamepad is the input in use it
-- shows the controller's own B picture and B or A skips. Off: the first big pink pill. Read once as the screen is
-- built (UI/LoadingScreen, shared/LoadingScreenRules.SKIP_FLAG). Client only; needs loadingScreen on to be seen.
return { default = "off" }
