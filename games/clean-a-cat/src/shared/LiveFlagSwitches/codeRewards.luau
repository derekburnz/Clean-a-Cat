--!strict
-- codeRewards (issue 4617): the Shop's Codes tab says exactly what a code gave: "You got 3 Bubble Crates!" after
-- Redeem, and on each used code its reward's own picture, how many and its name. CodeService sends the words
-- (CodeRules.shown) and, for a player with used codes, reads the code list as they join. Off: "Yours!" and the plain
-- pictures. Server and client; needs codes and codesTidy.
return { default = "off" }
