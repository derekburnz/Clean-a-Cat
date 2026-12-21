--!strict
-- rowTapWide: (routine upkeep, nightly UI gate DeviceWordsPadPill at smallphonedev) UI/WindowTabs draws a tab pill that
-- shows its picture alone (no room for words) inside a button at least a 44 px tap wide, not only tall. With the Spa
-- decor tab (spaDecorTab) the Build window's row fell back to pictures, and with a controller's bumper pictures beside
-- them the three taps were 37.5 px wide on a 667 x 375 phone. Client only; off by default
return { default = "off" }
