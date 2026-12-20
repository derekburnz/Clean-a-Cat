--!strict
-- adventSnappy: (issue 3578, Derek 2026-12-19) the advent card answers a tap at once: the tapped door shows opened
-- before the server's answer (pending, dropped after AdventViewRules.PENDING_SECONDS if the server never lists it), and
-- the card is not drawn again while nothing changed, so a redraw never destroys a door mid tap. Read by
-- AdventController and UI/AdventCard. Client only; the server still decides and pays.
return { default = "off" }
