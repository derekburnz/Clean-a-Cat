--!strict
-- exampleFeature: an example to copy. A live switch is one file here, named after the switch (letters and digits,
-- no underscore). Say what the switch does, its issue and which module reads it, in this comment. The one line of
-- code says its default: "off" for a new feature (off unless the store says true), "on" for a kill switch (on
-- unless the store says false). LiveFlags adds it to KEYS and OFF_BY_DEFAULT; nothing else to edit. Its go-live line
-- is docs/growth/go-live/exampleFeature.md. Never on live.
return { default = "off" }
