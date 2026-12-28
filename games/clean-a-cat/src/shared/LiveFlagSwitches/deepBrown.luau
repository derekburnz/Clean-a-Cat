--!strict
-- deepBrown (issue 4899): on a brown cat (Cocoa, Hazel, Fudge, Bramble, Acorn, Waffle, Bean) the mud is a deep brown that
-- shows. With trueBrown alone it is nearly the colour of their fur, so a dirty one looks clean and the player cannot see
-- what to scrub. Every other cat's mud is unchanged. Colours only. Needs trueBrown on. Read by client/Effects/GrimeCoat.
-- Go-live: docs/growth/go-live/deepBrown.md.
return { default = "off" }
