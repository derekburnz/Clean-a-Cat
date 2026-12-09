--!strict
-- tubNoPill: (issue 2595, Derek 2026-12-09: "since cats automatically go into tub now no need to show the put in tub
-- button (make it automattically do it for spudds tutorial cat also)") the walk-up drop of autoTubDrop runs (with that
-- switch off too), the carry's "Put in tub" pill is no longer drawn (the drop still reads it; E still works), and the
-- opening's kitten Suds goes into the tub the same way: walking within CarryRules.AUTO_PLACE_REACH of the tub with him
-- in the arms sets him down, with no "Wash him" pill (CarryController, OpeningController, PromptController's
-- PillHidden). First session, client only.
return { default = "off" }
