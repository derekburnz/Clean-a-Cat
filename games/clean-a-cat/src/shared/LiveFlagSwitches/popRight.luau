--!strict
-- popRight (issue 3892): the crate popups put right. Each crate's popup shows that crate's own picture (needs
-- cratePics), a notice shows the icon the server named when its words name nothing (the CatPass level toast had an
-- empty tab), "You got a crate! Open it in Pets" stays away while a crate window is open, and the pet card is solid.
-- Client look only (shared/ToastRules, UI/ToastCard, UI/RewardPop, UI/init); FreeRewardService names its crate's icon.
return { default = "off" }
