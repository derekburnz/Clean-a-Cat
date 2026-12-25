--!strict
-- textFloorTrue: (issue 4517) the least size of the screens' words follows the screen: 14 px on a phone, 19 on a PC. Roblox
-- counts that least size in screen px, so on a phone it stayed at 19 and small words drew a third larger than the
-- room each screen gives them: price tags over pictures, amounts over the ends of their pills. Client only.
return { default = "off" }
