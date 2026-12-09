--!strict
-- eventIcons (issue 2336, Derek 2026-12-08: "too much text on some of the events, like Speedy Day Build event. 15
-- minutes left is just a long banner taking up a lot of space ... no need to put bubbles outside of every single UI
-- ... just like a symbol and go like Speedy Day, and then if someone clicks into it, have explain more"): the day
-- event line is the picture and a short name ("Speedy Day") in white words with an ink outline, no pill and no time;
-- its card (dayTheme's) opens on a tap with the full name, what it does and the time left. The live events banner
-- under the coins is a picture and a few letters per effect ("2x" beside the coin), no cream pill; a tap shows the
-- full lines for a few seconds. Read by UI/DayBanner (DayViewRules.short) and UI/EventBanner (EventViewRules).
-- Client only. Its go-live line is docs/growth/go-live/eventIcons.md.
return { default = "off" }
