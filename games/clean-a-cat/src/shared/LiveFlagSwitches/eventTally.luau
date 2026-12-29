--!strict
-- eventTally: (issue 4826) Roblox shows no custom event of the game since 2026-12-24, so the server also counts a few of
-- them itself, in our own DataStore, and health.yml reads that when it holds more. shared/EventTallyRules.luau,
-- server/Services/EventTallyService.luau. Analytics only: fixed words and counts, no name or id. Off: counts nothing.
return { default = "off" }
