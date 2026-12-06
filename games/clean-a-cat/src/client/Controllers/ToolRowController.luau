--!strict
-- ToolRowController: (switch pickTool, issue 1752) joins Spa/PickTool to the HUD's row of wash tools. PickTool says
-- when the row at the bottom should stand in for the side table and what it holds; the HUD draws it and hands a tap
-- on a tile back. Client only: nothing is sent from here (ScrubController reports the pick for the wash clock).
local PickTool = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PickTool"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local ToolRowController = {}

function ToolRowController.Init(_controllers: { [string]: any }) end

function ToolRowController.Start()
	PickTool.rowChanged:Connect(function(row)
		UI.setToolRow(row)
	end)
	PickTool.rowWiggled:Connect(function(index: number)
		UI.wiggleToolRow(index)
	end)
	UI.onToolRow(function(index: number)
		PickTool.pressRow(index)
	end)
	PickTool.rowWired() -- from now the row can stand in for the table
end

return ToolRowController
