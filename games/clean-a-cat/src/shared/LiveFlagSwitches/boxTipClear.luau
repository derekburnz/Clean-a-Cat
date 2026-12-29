--!strict
-- boxTipClear: in the opening the tip "Walk to the box" is hidden while the closed box's big arrow meets it on the
-- screen: from far away the arrow reaches up under the tip, which covered its top half (OpeningTipRules,
-- BoxPointRules, OpeningController; issue 5094). It is back as soon as the two are apart. Needs boxPoint and boxTip.
-- Client only. First session change.
return { default = "off" }
