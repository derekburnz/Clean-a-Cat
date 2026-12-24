--!strict
-- furRipple (issue 4176; Derek, 2026-12-23: "make the blow dry show very gentle ripple in fur when blowing"): while
-- the dryer blows (Moments.DryStart to DryStop) a slow soft wave of light and shade spreads over the coat pieces near
-- the air stream and fades when it stops. Colours only, drawn by Effects/BrushShine from Effects/FurRipple's rules:
-- no piece moves, no fur puffs, none with Reduced Motion. A look on the player's device: nothing sent or saved. Needs
-- a dry step (handDryer, or a built Blow Dryer station). Read by Controllers/EffectsController.
return { default = "off" }
