--!strict
-- bestPoint: a first-time yellow arrow beside the Pets window's Equip Best button (issue 4168; Derek 2026-12-23:
-- "also add a context tutorial after they finish up with opening crates to just point at equip best next time they
-- open pet menu"). It shows on the Pets tab once the player holds no crate still to open, has a pet that Equip Best
-- would put on and has never pressed the button; the press saves the mark "equipBest" (BubbleRules.MARKS) and it
-- never shows again. Rules: EquipPointRules; EquipPointController holds the arrow (UI/GuideArrow). Needs petsWindow,
-- equipBest and sudsBubble (the server keeps marks only with it on); arrowClear places it clear of buttons and
-- words. Client only but for the mark. First session change.
return { default = "off" }
