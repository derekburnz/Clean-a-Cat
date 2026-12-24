--!strict
-- zoomNear: the camera zooms out at most CameraZoomController.MAX_ZOOM_NEAR studs (32), a little closer than zoomCap's
-- 40 (issue 4164, Derek 2026-12-23). Read by client/Controllers/CameraZoomController. Needs zoomCap on; off, the cap
-- is 40 again.
return { default = "off" }
