--!strict
-- keepFull (issue 4677): a window opened again with other rows than before keeps its list as tall as its frame, when the
-- new rows still fill it. Without it an iPad mini's Shop showed an empty band under the Passes. Client only
-- (UI/Window keepAgain); needs windowSteady.
return { default = "off" }
