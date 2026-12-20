---
name: epic-lilac
description: Epic pet circles lilac, not pink, under the warm theme (issue 3583, epicLilac, PR 3589)
---
- Derek 2026-12-19 7:44 PM ET: "make the epic background of circle look more purple then pink" (Pets window, Dragon and Midas).
- Cause: Portraits.draw tints a tile with the rarity colour lightened toward white. WarmTheme keeps only the exact Kit.RARITY colours, so the pale Epic lilac was mapped to blush pink.
- Fix behind switch epicLilac: Portraits tags an Epic tile with attribute `WarmKeep`; WarmTheme (`KEEP_TAG`) leaves that piece's background alone. Any rarity tint that must stay can use the same tag.
- PR 3589 merged 2026-12-19. epicLilac off on live until Derek's go.
- Follow-up issue 3639, PR 3640 (merged 2026-12-19): Snow Globe chip and odds head stayed pink (own Epic hex B36BFF in GachaViewRules; other screens lighten Epic). WarmThemeRules.isTintOf keeps Kit and Gacha Epic and any tint toward white under epicLilac. A new screen with its own Epic hex must be added to WarmTheme EPICS.
- Trap: StyLua sorts requires by name; cloud has no stylua binary outside prepush, so fix the order by hand from its diff.
