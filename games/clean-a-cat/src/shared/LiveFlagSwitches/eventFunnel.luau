--!strict
-- eventFunnel: the Winter Bells funnel event_v1 (issue 2987, shared/EventFunnelRules.luau,
-- server/Services/EventFunnelService.luau): event_seen, first_bells, booth_opened, first_bell_buy, third_bell_buy,
-- once per save, only while the event runs. booth_opened comes from the device's open window report, which the client
-- sends with leaveTrack on. Analytics only: players see nothing.
return { default = "off" }
