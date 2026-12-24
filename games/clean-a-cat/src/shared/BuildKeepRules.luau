--!strict
-- BuildKeepRules (switch buildKeep, issue 4286): the keys the Build window compares to keep a piece it drew. A key holds
-- everything the piece shows, so two equal keys draw the same piece. Pure, so the unit tests can run it.
--   BuildKeepRules.rowKey(row, say, marks)  one row's key: every field of the row, `say` its small line as drawn, and
--                                           `marks`, whatever else its look depends on
--   BuildKeepRules.tabsKey(tabs, marks)     the tab row's key
local BuildTabRules = require(script.Parent:WaitForChild("BuildTabRules"))
local BuildViewRules = require(script.Parent:WaitForChild("BuildViewRules"))

local BuildKeepRules = {}

BuildKeepRules.FLAG = "buildKeep"

-- A value as one string: a table's fields in the order of their names, so a field added to a row later counts too.
local function text(value: unknown): string
	if type(value) ~= "table" then
		return `{typeof(value)}:{value}`
	end
	local fields: { string } = {}
	for name, inner in value :: { [any]: unknown } do
		table.insert(fields, `{name}={text(inner)}`)
	end
	table.sort(fields)
	return `\{{table.concat(fields, "\31")}\}`
end

function BuildKeepRules.rowKey(row: BuildViewRules.Row, say: string, marks: { string }): string
	local shown = row
	if row.state == "running" then
		-- a running build's words count down: only the line as it is drawn matters, not the seconds behind it
		shown = table.clone(row)
		shown.say = ""
	end
	return table.concat({ text(shown), say, table.concat(marks, "\31") }, "\30")
end

function BuildKeepRules.tabsKey(tabs: { BuildTabRules.Tab }, marks: { string }): string
	local parts: { string } = {}
	for _, tab in tabs do
		table.insert(parts, `{tab.name}:{tab.dot}`)
	end
	return table.concat({ table.concat(parts, "\31"), table.concat(marks, "\31") }, "\30")
end

return BuildKeepRules
