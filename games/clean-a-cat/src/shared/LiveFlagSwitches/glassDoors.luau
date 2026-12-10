--!strict
-- glassDoors: the spa front's glass doors (issues 2775 and 2776; Derek 2026-12-10: "glass doors that open and close
-- smoothly with good animations at the front of spa"). On, every plot a player has gets a copy of
-- CleanACat_Prop_GlassDoors in its entrance on each client, and the two leaves slide open for a player, a customer or
-- a pet near the doorway and shut behind them. Client only and cosmetic: the doors never block a player, a tap or
-- the camera, and with Reduced Motion they stand open. Read by Effects/GlassDoors (bound in EffectsController).
-- Needs spaPlot. Off: the entrance is open as before.
return { default = "off" }
