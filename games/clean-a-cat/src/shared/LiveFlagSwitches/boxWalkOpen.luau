--!strict
-- boxWalkOpen: the opening's closed box opens by itself as the player walks up to it, and Suds in the open box gets
-- the big arrow with "Take" over it, a tap on which takes him (BoxWalkRules, OpeningController, Effects/BoxPointer;
-- issue 4724). A tap on the box still opens it, and standing still opens nothing.
return { default = "off" }
