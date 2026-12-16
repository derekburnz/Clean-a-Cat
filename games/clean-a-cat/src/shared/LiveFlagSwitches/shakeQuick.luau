--!strict
-- shakeQuick: the next wash step takes input 0.2 s into a full bar's shake instead of 0.7 s (issue 3150); the shake
-- still plays. Number in shared/WashWaitRules (shakeLock); read by client/Controllers/ScrubController. Client only.
-- Touches the first session's wash.
return { default = "off" }
