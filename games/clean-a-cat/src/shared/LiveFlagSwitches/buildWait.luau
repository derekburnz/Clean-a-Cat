--!strict
-- buildWait: the custom event build_wait (issue 4590, shared/BuildWaitRules.luau,
-- server/Services/BuildWaitService.luau): whether players leave while a build is running, which build and how long was
-- left, beside how often they leave with nothing building. Analytics only. Needs builds.
return { default = "off" }
