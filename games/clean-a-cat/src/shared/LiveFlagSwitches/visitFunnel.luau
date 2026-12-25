--!strict
-- visitFunnel: the funnel visit_v1 (issue 4532, shared/VisitFunnelRules.luau, server/Services/VisitFunnelService.luau):
-- one run per visit, joined and then a step at 1 to 10, 15, 20 and 30 minutes and 1 hour, to see when players leave.
-- Analytics only. Needs nothing.
return { default = "off" }
