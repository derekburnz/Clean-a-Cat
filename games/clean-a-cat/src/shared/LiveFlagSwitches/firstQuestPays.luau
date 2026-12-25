--!strict
-- firstQuestPays: the first Main Quest ("Wash 2 cats") pays by itself after the 2nd cat (issue 4575; Derek 2026-12-25:
-- "for main quest make it auto claim after getting your 2nd cat not make player claim"). Its card shows Done! with no
-- Claim to tap; once the recap is gone the coins fly and the next quest shows. Later quests still wait for a tap.
-- Rules: FirstQuestPayRules; FirstQuestPayController asks with the Claim remote, UI/HUD/QuestTracker hides the button.
-- Needs questTapClaim. Client only. First session change.
return { default = "off" }
