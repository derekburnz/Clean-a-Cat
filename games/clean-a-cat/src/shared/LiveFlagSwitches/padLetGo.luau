--!strict
-- padLetGo: issue 4421: on a controller B lets go of a ring on the HUD, so the stick walks again, and Drop answers Y
-- (Q on a keyboard) only while no menu is open (UI/PadMenu, UI/HUD/DropButton). Needs padMenu. Client only. First
-- session.
return { default = "off" }
