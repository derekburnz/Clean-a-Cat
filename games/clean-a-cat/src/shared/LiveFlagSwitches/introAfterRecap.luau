--!strict
-- introAfterRecap (issue 3879): the Event Booth intro (bellIntro) waits until the wash results card has closed, so it never
-- covers the coin rows or Claim (BellIntroRules.resultsHold; read by Controllers/BellIntroController). Needs bellIntro.
return { default = "off" }
