--!strict
-- crateFlow: a cat crate opening as one smooth moment (issue 3741, CrateFlowRules). The pet roll starts smooth from
-- still once its strip has drawn, ticks as cards pass the marker, lands with a burst, chime and (Epic up) flash sized
-- to the pet's rarity, and fades out into the pet card, which then shows the pet at once with no second crate
-- opening. Read by UI/PetRoll, UI/RewardPop and Effects/RollBurst. Client only. Never on live without Derek's word.
return { default = "off" }
