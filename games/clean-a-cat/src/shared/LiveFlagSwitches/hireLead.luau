--!strict
-- hireLead: on the guide's hire a helper step the goal arrow sits on the Helpers button, then on Hire inside the
-- window, until the helper is hired; the "Take the cat" finger stays away meanwhile (issue 3798). HireLeadRules.leads,
-- read by client GuideController (lead) and FirstTaskController (spot). First session change: live on Derek's word.
return { default = "off" }
