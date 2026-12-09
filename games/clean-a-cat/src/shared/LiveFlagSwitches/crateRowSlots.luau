--!strict
-- crateRowSlots: (issue 2548; Derek 2026-12-09: the rarity tags in the crate window "not in the same line", "make
-- sure that it's in a set spot where it doesn't move") every row of the crate window's chance list keeps its name,
-- rarity tag, boost and perk lines in the same places: the lines start at one height whether a pet has a perk line
-- or not, every tag starts at one x after the longest name, and either every tag sits beside its name or every one
-- under it (UI/CrateWindow); client only; off by default
return { default = "off" }
