--!strict
-- calmCards (issue 3164, the wash loop timing run, PR 3162: "A special visitor!", "You got a crate!" and "Build an
-- upgrade" opened by themselves after the recap and Next cat and held the fetch about 6 s): Suds's guide cards never
-- show as a recap closes; they wait until the player stands free (CalmCardRules) and show small at the top right,
-- with the floor trail on "Show me" only. The opening's own cards are unchanged. Client only. First session.
return { default = "off" }
