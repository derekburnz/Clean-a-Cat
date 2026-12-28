--!strict
-- lookSpread: the join on a slow device (issue 4685, UI/LookTurns): when the HUD and the menus arrive, the pieces no
-- one sees yet get their warm colours (UI/WarmTheme) and word edges (UI/TextInk) a few each frame, or when their
-- window is shown, not all in one go. What is on screen is still done at once. Nothing looks different.
return { default = "off" }
