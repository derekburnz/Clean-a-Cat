--!strict
-- saveSettings: (issue 2316, with settingsCard) the Settings card values (music, sounds, less shake, less sparkle, HUD
-- size, rare finds) are kept in the save field settings: the server sends them on join (PlayerSettings) and the client
-- sends a change once the player stops for a second (RequestSaveSettings, 1 a second, every value checked); off:
-- nothing is sent or saved and the card starts at the defaults each visit, as before; a saved field is kept untouched
return { default = "off" }
