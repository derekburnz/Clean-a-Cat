--!strict
-- siteFit (issue 3725; Derek, 2026-12-21: "the water jug build is way too big of constructions area"): a build with a
-- copy at several places (a Rinser on every tub, the seats) is worked at the copy nearest the player, so his site and
-- round are that one copy's size. Client: Effects/BuilderRounds (target), Effects/BuildScene (spotOf near, the finish
-- scene's builder). Off by default; never on live without the owner's word.
return { default = "off" }
