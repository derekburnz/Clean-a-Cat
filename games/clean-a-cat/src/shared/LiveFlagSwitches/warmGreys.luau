--!strict
-- warmGreys: under warmTheme, the lilac greys (a locked, busy, taken or not-yet row, the grey buttons and the Looks
-- tabs: C9C4CF, E6E1EA, A39DAA and their kin) turn a plain grey of the same lightness, not the raspberry pink the
-- mid purple map gave them (issue 3439, seen in PR 3431's thread). Needs warmTheme. UI/WarmTheme passes it to
-- WarmThemeRules.fill. Client only.
return { default = "off" }
