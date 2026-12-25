--!strict
-- mainQuestPays: every Main Quest pays by itself when it is finished (issue 4575; Derek 2026-12-25: "All the main quests
-- were supposed to be auto-claimed when finished, especially on mobile, instead of having to manually click."). The
-- card shows Done! with no Claim to tap; once it is in plain view the coins fly and the next quest shows. Rules:
-- MainQuestPayRules; MainQuestPayController asks with the Claim remote, UI/HUD/QuestTracker hides the button. Stands on
-- questTapClaim, which must stay on. Client only. First session change.
return { default = "off" }
