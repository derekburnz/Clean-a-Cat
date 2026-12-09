--!strict
-- warmTheme (issue 2543, Derek 2026-12-09: "the pure purple ... Don't use that design"): every purple under the
-- PlayerGui (window bodies, the deep purple panels, the purple ink outlines, the dark backdrop) turns to the white
-- and soft pink look: blush body, raspberry panels, a warm berry brown ink. Rarity colours stay. UI/WarmTheme reads
-- it, with the map in WarmThemeRules. Client only, no remote or save field.
return { default = "off" }
