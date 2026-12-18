--!strict
-- legendPolish (issue 3513, Derek 2026-12-17): the Index's rarity legend redrawn in the white and pink theme (white
-- pills with a rarity colour strip, a progress bar and count, the block in view in pale pink with a rarity ring) and
-- the Index list's thin ink scroll bar replaced by a rounded pink track with a berry thumb that can be dragged
-- (UI/LegendPill, UI/ScrollTrack, read by UI/IndexTabs; rules in LegendPillRules, ScrollTrackRules). Needs
-- indexLegend. Client only, nothing saved.
return { default = "off" }
