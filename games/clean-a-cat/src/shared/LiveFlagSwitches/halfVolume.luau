--!strict
-- halfVolume: (issue 2530, Derek 2026-12-09: "usually 100% is too loud") a player who has not moved the Music or
-- Sounds slider yet starts with both at half (SettingsRules.START_LEVEL); a moved or saved level always wins. Needs
-- settingsCard. First session, so off by default (SettingsRules.startDefaults, SettingsController); client only; no
-- remote or save field change
return { default = "off" }
