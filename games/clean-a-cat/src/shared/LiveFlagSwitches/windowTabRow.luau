--!strict
-- windowTabRow (issue 2551): a window group's tabs (Cats: Index, Pets, Looks; Shop, Build, Quests, Claim, Daily,
-- Settings) leave the title band and stand in their own row under it as pills with a picture and a word. Read by
-- UI/WindowTabs. Client only; off by default.
return { default = "off" }
