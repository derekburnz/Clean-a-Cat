--!strict
-- fillOnce: (issue 4425) the Profile card and the CatPass open at their real size the first time too. Profile stood
-- far too tall for two frames, and the CatPass grew its tiles 0.3 s after it opened on a tablet and a TV. Client only.
return { default = "off" }
