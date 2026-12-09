--!strict
-- builderAway: the builder and his toolbox stand by the builder board only while a build or upgrade runs or waits to
-- be tapped finished; he stays a few seconds after the last one so the finish moment has him, and comes and goes with
-- a dust puff (issue 2493). StationService and BuilderAwayRules read it, Effects/BuilderPuff the puff.
return { default = "off" }
