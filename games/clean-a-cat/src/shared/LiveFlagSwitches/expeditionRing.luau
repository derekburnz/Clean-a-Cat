--!strict
-- expeditionRing (issue 3720; Derek 2026-12-21: "expeditions menu should auto open when on the stand area"): with
-- expeditionDesk on, walking onto the Expedition check-in's mint half ring in the Cat Hotel lobby opens the
-- Expeditions window by itself and walking off closes it, the town stands' walk-up rule (WalkUpController, station
-- "Expedition"; ExpeditionDeskRules.ringOn, RING_RADIUS). The desk's hand prompt is off while the ring works. Client
-- only. Off: the window opens from the prompt only, as it shipped.
return { default = "off" }
