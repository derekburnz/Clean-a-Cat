--!strict
-- starterPlain (issue 4190, Derek 2026-12-23: "the sparkling gold part around starter pack is just obnoxious and not
-- needed remove it"): the Starter Pack shows plain everywhere. The HUD ad has no gold rays and no gold glow behind
-- Midas, no shadow bar under him (issue 4294) and nothing there turns or pulses (UI/HUD/StarterAd), every Starter Pack picture is Midas without the painted
-- sparkles (UI/HUD/Icons.draw: the ad, the phone tile, the window, the Shop cards), and no light sweeps across the
-- pack's big Shop card (UI/ShopLook). Rules in StarterViewRules. Needs nothing: no save, no remote, no upload.
return { default = "off" }
