--!strict
-- soapNoCard (issue 3148, the wash loop timing run: "Buy the Bubble Soap" opened by itself right after Next cat, against
-- "no menu opens by itself"): Suds's newSoap guide card is never due (BubbleController.facts). The Build window's
-- tab dot and the Next goal still point at Bubble Soap. Client only. First session.
return { default = "off" }
