--!strict
-- rollNow (issue 3898; Derek 2026-12-22: "dont give a confirm for roll in snowglobe gacha just do it"): one tap on a
-- Snow Globe roll's bell price, or on a free roll, rolls at once with no "Roll?" step. A double tap still rolls once.
-- Robux rolls keep Roblox's own prompt and the shard shop keeps its second tap. Read by UI/GachaWindow.
return { default = "off" }
