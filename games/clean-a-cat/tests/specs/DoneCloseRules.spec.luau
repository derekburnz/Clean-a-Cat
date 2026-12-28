--!strict
return function()
	local DoneCloseRules = require(game:GetService("ReplicatedStorage").Shared.DoneCloseRules)

	local function on(_flag: string): boolean
		return true
	end
	local function off(flag: string): boolean
		return flag ~= DoneCloseRules.FLAG
	end
	-- as before claimClose, and with goals the server claims by itself
	local function noClaimClose(flag: string): boolean
		return flag ~= DoneCloseRules.CLAIM_FLAG
	end
	local function autoClaims(flag: string): boolean
		return flag ~= "questTapClaim"
	end

	describe("DoneCloseRules (doneClose)", function()
		it("closes the Build window after Upgrade the Brush", function()
			expect(DoneCloseRules.closes("brush2", "wash10", on)).to.equal("Build")
			expect(DoneCloseRules.closes("sponge2", nil, on)).to.equal("Build")
		end)

		it("keeps the window open when the next goal is in it", function()
			expect(DoneCloseRules.closes("hireJo", "joLevel2", noClaimClose)).to.equal(nil)
			expect(DoneCloseRules.closes("shampooBuy", "shampoo1", noClaimClose)).to.equal(nil)
			expect(DoneCloseRules.closes("shampooBuy", "shampoo1", autoClaims)).to.equal(nil)
			expect(DoneCloseRules.closes("hireJo", "wash10", on)).to.equal("Helpers")
		end)

		it("closes it anyway when the done goal waits for its Claim (claimClose)", function()
			-- (shampooFirst, issue 4700) with that switch the shampoo's tab stays for Use: ShampooFirst.spec
			local function noFirst(flag: string): boolean
				return flag ~= "shampooFirst" and on(flag)
			end
			expect(DoneCloseRules.closes("shampooBuy", "shampoo1", noFirst)).to.equal("Supplies")
			expect(DoneCloseRules.closes("sponge2", "secondTub", on)).to.equal("Build")
			expect(DoneCloseRules.closes("seats1", "counter1", on)).to.equal("Build")
			expect(DoneCloseRules.closes("shampooBuy", "shampoo1", off)).to.equal(nil)
		end)

		it("closes nothing for goals with no button in a window, or with the switch off", function()
			expect(DoneCloseRules.closes("wash3", "hireJo", on)).to.equal(nil)
			expect(DoneCloseRules.closes(nil, nil, on)).to.equal(nil)
			expect(DoneCloseRules.closes("brush2", "wash10", off)).to.equal(nil)
		end)
	end)
end
