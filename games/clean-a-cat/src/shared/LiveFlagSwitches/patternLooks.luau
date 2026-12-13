--!strict
-- patternLooks (issue 2997; Derek 2026-12-12: "add more wallpapers/sign skins like the bubble one where its not just a
-- solid color"): four patterned wallpapers (Candy stripes, Picnic plaid, Diamonds, Paw prints) bought once with coins
-- from Looks > Spa decor and worn in the theme slot (PatternLookRules, PatternLookService, PassWearRules.PATTERN); the
-- pattern is built on every inside wall (WallPatternRules, Util/SpaInside), the outside takes its colours, and the
-- spa's name signs show a matching pattern rim, the Bubble wallpaper's too (client Spa/SignPattern). Looks only.
-- Needs passWear, catPass and cosmeticsMenu (insideLooks for the pattern, outsideLooks for the outside). Server and
-- client. Held off on dev until the tile pictures are uploaded (dev-switch-hold.txt).
return { default = "off" }
