---
name: dirt-steps
description: Fewer wash steps for cleaner cats, dry/claws/perfume by dirt level (issue 3804, dirtSteps, PR 3812)
---
- Derek 2026-12-21 10:12 AM ET: not the full minigames for less dirty cats; scrub, bow, photo always; dry, perfume, claws optional, more steps for rarer or dirtier cats. Vault wash-loop line added.
- dirtSteps (off, needs dirtLevels): level 1 no extras, 2 dry, 3 dry + claws, 4 dry + claws + perfume. Epic, Legendary, special keep perfume at any level (rareSteps). Foam, rinse, brush stay on every wash (my reading: Derek named only dry, perfume, claws).
- Claws already came only at levels 3 and 4 (DirtRules.EXTRA_NEEDS); before this, every customer got the hand dry and only Epic+ the perfume.
- Client only (shared/DirtStepRules, ScrubController driesForDirt). No server, pay or timing change. Change levels via DRY_FROM and PERFUME_FROM.
- Trap: running stylua on tests/ reformats unrelated main specs; run it on the changed files only.
