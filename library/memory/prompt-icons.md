---
name: prompt-icons
description: Pictures on world prompt pills (issue 3839, promptIcons, PR 3842): picks, limits, traps
---
- Ask: first minute pass (issue 3685 finding 4) found world prompt pills words only. Switch promptIcons (needs smallPrompts).
- Build: shared/PromptIconRules.PICKS maps pill words (lower case, end marks dropped) to existing HUD icons: Open! Gift, Pick up / Take Hand, Wash him / Wash QuestWash, Put in tub Station, Open crate / Look inside Crate. PromptController uses it only when the prompt has no PillIcon attribute and is not the take pill. Pictures preloaded at Start when on. No new uploads.
- Coordinator asked the same day for every world pill: PICKS also has the town, board and spa stand words; STARTS matches word starts for names and prices (Buy Coins, Build/Building Build, Hire/Takes: Helper, Finish now Finish, Unlock Lock). A new prompt's words need a line there or it shows no picture.
- Trap: the cloud UI gate does not draw world BillboardGuis, so no gate scene; a to-scale drawing is in shared folder work/3839-prompt-icons/ (pills.py redraws it; Fredoka One from fonts.googleapis.com works in the cloud).
