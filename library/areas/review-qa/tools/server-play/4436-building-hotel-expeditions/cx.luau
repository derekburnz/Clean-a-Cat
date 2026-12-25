local Dec, W, CR = S("DecorCrateRules"), S("PassWearRules"), S("CatalogueRules")
boot()
local id = 300
local function case(name, wear, builtBefore)
	id += 1
	local s = rich({ coins = 1000 }) s.workers = {}
	s.stations.BubbleWallpaper = nil
	s.decorCrates = 1
	s.catPass = { season = 1, points = 0, items = { ["theme:Mint"] = true }, wear = wear }
	all.DataService.stored[id] = s
	local a = join("P" .. id, id, {}) for _ = 1, 60 do if a:save() then break end task.wait(0.2) end task.wait(3)
	a:up(Dec.REMOTE) task.wait(2.5)
	local up = {} for _, c in plotOf(a:slot()):GetChildren() do if c.Name == W.THEME_MODEL then table.insert(up, tostring(c:GetAttribute("PassThemeSlot")) .. "=" .. tostring(c:GetAttribute("PassThemeId"))) end end
	table.sort(up)
	say("INFO", name, "built", a:save().stations.BubbleWallpaper, "stands", table.concat(up, " "), "saved", a:save().catPass.wear.theme, "|", a.notices[#a.notices])
	a:leave(true) task.wait(1)
	local b = join("P" .. id, id, {}) for _ = 1, 60 do if b:save() then break end task.wait(0.2) end task.wait(3)
	say("INFO   after rejoin", b:save().catPass.wear.theme) b:leave(true) task.wait(1)
end
case("plain walls", {})
case("Mint walls on", { theme = "Mint" })
case("a wreath on, plain walls", { themeHoliday = "Wreath" })
