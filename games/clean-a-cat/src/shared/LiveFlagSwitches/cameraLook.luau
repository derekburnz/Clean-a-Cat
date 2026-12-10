--!strict
-- cameraLook (issue 2793): camera mode's look rows in Settings (UI/Settings, UI/CameraMode, rules in
-- shared/CameraLookRules). While camera mode is on, "Time of day" locks the sky and light to day, dusk or night
-- (Effects/Sky.setLock), so video cuts match across sessions and inside or outside a spa, and "Zoom" sets the camera's
-- field of view from close cat shots to wide spa shots. Never saved; camera mode off puts both back. Off: no rows.
return { default = "off" }
