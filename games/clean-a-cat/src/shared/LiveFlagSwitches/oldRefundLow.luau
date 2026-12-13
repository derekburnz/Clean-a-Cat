--!strict
-- oldRefundLow: (issue 2971) an old save's one time build refund (BuildRules.oldRefund) pays the lower of the item's
-- untuned price and its price under today's switches, so a VIP Room built for 100 before tubBuilds no longer pays back
-- 15,000 under noVipRoom; server only
return { default = "off" }
