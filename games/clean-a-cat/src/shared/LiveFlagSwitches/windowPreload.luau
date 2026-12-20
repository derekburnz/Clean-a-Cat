--!strict
-- windowPreload (issue 3649): windows open with their pictures already fetched, never popping in on a first open. A
-- second after the join's own preload (switch firstPreload) is in, every other clean cat and pet portrait, each pet's
-- whole picture and each player's Town map face load in small batches. Client only (UI/Preload, shared/PreloadRules).
return { default = "off" }
