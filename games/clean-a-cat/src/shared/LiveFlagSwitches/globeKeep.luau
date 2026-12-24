--!strict
-- globeKeep (issue 4287): the Snow Globe window built all its pieces again on every open and every change (about 626 an
-- open). With it on (and eventClear), the drawing is kept between opens, and a change builds again only the card it
-- shows on. Client only, read by UI/GachaWindow. Never changes what is shown.
return { default = "off" }
