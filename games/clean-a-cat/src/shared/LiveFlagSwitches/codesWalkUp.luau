--!strict
-- codesWalkUp: (with codeStall, codes and storeTabs; issue 2335, Derek 2026-12-08: "the Codes Cat stand, where if you
-- go up to it, it automatically opens ... have it open into the store so that people have to see the store first ...
-- but should be able to see the Codes tab") walking onto the Codes stand's ring, on the street or in town, opens the
-- Shop on Featured with its Codes tab glowing; walking away closes it. Once a visit, only when no window, wash or
-- tutorial is in the way; a Shop closed by hand stays shut until the player walks away and back. Derek's own
-- exception to "no menu opens by itself". The stand's hand prompt stays and still opens Codes (WalkUpRules,
-- Controllers/WalkUpController); client only; off by default
return { default = "off" }
