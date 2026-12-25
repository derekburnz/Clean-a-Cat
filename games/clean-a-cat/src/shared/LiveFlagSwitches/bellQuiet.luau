--!strict
-- bellQuiet (issue 4585, Derek 2026-12-25: "remove the bell pop-ups from washes. It just adds too much bloat"): the
-- Winter Bells "+N" chip (hudDeclutter, bellWait, bellBeside) never shows. Bells are earned and spent as before, and
-- the total stays in the Event Booth window. Read by UI/HUD/BellPill. Client only.
return { default = "off" }
