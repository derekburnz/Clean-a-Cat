--!strict
-- stepLineRow: (issue 3226; Derek 2026-12-15: "the text like foam/scrub looks like it has overlapping text on top")
-- the wash step line's tool picture and word stand side by side in a row, so the word's label carries no padding
-- (kidWords kept the picture's room with a UIPadding on the label, and the letter-hole plugs of inkPlugs are copies
-- of the words drawn inside that label). Client only: UI/HUD. Needs kidWords (without it the line has no picture and
-- nothing changes). Off: the padded label, as before.
return { default = "off" }
