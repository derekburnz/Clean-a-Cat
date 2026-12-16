--!strict
-- helperHandOver: (issue 3344, Derek on live 2026-12-16) a helper carries the clean cat round the counter's open end
-- to the customer waiting for it in the lobby and hands it over there, instead of back to the counter. The owner's
-- device reports the waiting place (ReportHelperOwnerSeat); WorkerService works out where it is
-- (shared/HelperReturnRules). Needs helperFetch and helperWait. The longer walk comes off that helper's next wash, so
-- pay per hour is unchanged.
return { default = "off" }
