--!strict
-- helperPetTwo (issue 3928, Derek 2026-12-22: "show a 2nd box with pet beside the other box (only if they have the pass
-- and 2 pets equipped per helper)"): a hired helper's row in the Helpers window shows a second pet box beside the
-- first when the player has the Second pet slot pass and both of that helper's slots hold a pet; a tap on it opens Pets
-- with that slot picked. One pet, none or no pass: one box, as before. Read by UI/HelpersWindow
-- (HelperViewRules.secondPetOf). Needs helperPets. Client only.
return { default = "off" }
