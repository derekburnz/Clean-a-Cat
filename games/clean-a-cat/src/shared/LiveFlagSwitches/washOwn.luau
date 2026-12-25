--!strict
-- washOwn (issue 4428): every cat that goes into the tub starts with its own wash clock, its own hidden mark, the
-- Speedy Soap that is ready now and the brush owned now. A cat taken after another was given up kept the other cat's
-- clock (3 stars for a quick wash), and the first wash after buying a brush still took the old brush's strokes.
-- Read by WashOwnRules, which SpaService asks.
return { default = "off" }
