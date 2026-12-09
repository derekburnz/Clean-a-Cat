--!strict
-- gamepadNav (issue 2380): windows work with a gamepad alone. On a gamepad, a window that opens selects its first
-- button, the selection stays inside the window, B closes it and the selected button wears a thick gold ring
-- (UI/GamepadNav). Off: Roblox's own selection, as before. Needs a controller test on dev (Derek) before live.
return { default = "off" }
