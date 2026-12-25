-- Temporary, issue 4559: prints what a real Roblox server holds in Lighting after it loads the place. Read only.
local Lighting = game:GetService("Lighting")
local function read(target: Instance, names: { string })
	for _, name in names do
		local ok, value = pcall(function()
			return (target :: any)[name]
		end)
		print("LIGHT", target.Name, name, if ok then tostring(value) else "not readable")
	end
end
print("LIGHT PlaceVersion", game.PlaceVersion)
read(Lighting, {
	"Brightness",
	"ExposureCompensation",
	"Ambient",
	"OutdoorAmbient",
	"LightingStyle",
	"PrioritizeLightingQuality",
	"Technology",
})
for name, value in Lighting:GetAttributes() do
	print("LIGHT attribute", name, value)
end
for _, child in Lighting:GetChildren() do
	print("LIGHT child", child.ClassName, child.Name)
	read(child, { "Enabled", "TonemapperPreset", "Intensity", "Size", "Threshold" })
end
return "done"
