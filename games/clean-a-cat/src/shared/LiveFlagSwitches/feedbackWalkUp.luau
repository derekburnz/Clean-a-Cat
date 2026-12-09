--!strict
-- feedbackWalkUp: (issue 2418, Derek 2026-12-08: "having stands that automatically open when you go up to them are
-- nice") with walkUpStands the feedback mailbox (Postie Cat post box, PR 2417) opens its Send feedback card when a
-- player steps into its floor ring and closes it when they walk away; off, the mailbox keeps its hand prompt only. A
-- keyboard player gets the cursor in the note box only once they have stood still for a moment
-- (FeedbackRules.focusReady), so a held W never types "www"; touch and gamepad players get no keyboard until they tap
-- the box. No red "!": nothing waits there to claim. Same SendFeedback checks and limits. Client only
return { default = "off" }
