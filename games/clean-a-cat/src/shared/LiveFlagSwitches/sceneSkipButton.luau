--!strict
-- sceneSkipButton: (issue 4737, Derek 2026-12-27: "make the build animation a skip button in bottom right not tap to
-- skip because people will accidentally tap and ksip it") a build's finish scene and the Spa Level's scene end early
-- only on a Skip button at the bottom right, there from the first moment. A tap, click or jump press anywhere else does
-- nothing; the phone's thumbstick and jump button hide while it shows; a controller presses it with the button drawn
-- on it; a press in its first 0.6 s, the second tap of a double tap on Build, does nothing
-- (UI/SceneSkip, BuildMoment.skipOn, UI.syncControls); off by default
return { default = "off" }
