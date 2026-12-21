--!strict
-- counterLooks (issue 3769; Derek 2026-12-21: "certain decor like gingerbread counter only show on one side it should
-- change the entire look"): a worn counter look (the Gingerbread counter) paints the whole counter, the plot's counter
-- and a built Counter tier, in its colours (CounterLookRules, server Util/CounterLook, called from PassWearService),
-- not only the fronts its model brings; the counter's own colours come back when it comes off. Server only. Looks only.
return { default = "off" }
