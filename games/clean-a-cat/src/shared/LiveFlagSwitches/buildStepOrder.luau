--!strict
-- buildStepOrder: (issue 2497) the Build window lists its rows in the order a player takes them: tier by tier,
-- each spa
-- tier's pieces in the tier up's order, then the tier up, then the rest of that tier cheapest first; the Upgrades
-- rows cheapest first with locked bows after and owned ones last; built or owned rows last; kept in place while the
-- window shows. The blue number discs on the pieces go. Client only (BuildViewRules.order,
-- BuildWindowController, UI/BuildWindow); off by default
return { default = "off" }
