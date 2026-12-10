--!strict
-- cameraMode (issue 2777, Derek 2026-12-10: "a camera mode to settings that when toggled on hides all ui other then
-- settings etc good for videos"): the "Camera mode" row in Settings (UI/Settings). On, it hides every piece of UI on
-- this device (HUD, labels over things, name tags, chat, other players) but one gear back to Settings (UI/CameraMode).
-- Never saved. Off: the row is gone and camera mode ends.
return { default = "off" }
