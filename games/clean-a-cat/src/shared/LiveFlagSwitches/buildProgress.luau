--!strict
-- buildProgress: a pink progress bar on each running build pill in the Build window, first line steps (the tutorial
-- builds) take 10 s at most, and no Finish now offer or purchase while under 60 s are left (issue 2609; read by
-- BuildRules, BuildLineRules, FinishRules, BuildService, BuildTracker).
return { default = "off" }
