--!strict
-- thumbClear (issue 3240, from the all menus pass, issue 3223): on a touch screen the quick menu on the left (needs
-- hudQuick) keeps every button at least 8 px above the thumbstick's zone. Where two lines do not fit above it (a
-- Galaxy A06, 705 x 338) the buttons stand in one line under the top bar; if that line would reach the coins, the
-- second line starts to the right of the zone instead. Buttons keep their 44 px tap. Read by HUD/SideButtons through
-- shared/QuickFitViewRules. Client look only: no save, no remote, no price.
return { default = "off" }
