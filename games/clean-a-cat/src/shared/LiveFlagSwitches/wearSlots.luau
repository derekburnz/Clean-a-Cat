--!strict
-- wearSlots (issue 3768): one look per slot. Spa decor pieces of different parts stay on together (walls, counter,
-- lights, roof, holiday: a wallpaper no longer takes the counter look off), and a pet's hat and its collar or bow tie
-- are worn together. Server keeps one pick per slot in catPass.wear (PassWearRules.SLOT_KEYS); an old save's one look
-- stays on in its slot. Read by PassWearService, PetController and the Looks windows (PassWearRules.isOn, offAsk).
return { default = "off" }
