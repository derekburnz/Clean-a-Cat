--!strict
-- buildName: (issue 3939, with menuIcons) the HUD's Upgrade button, the Build window's title and its round tab all read
-- "Build", with a house and a hammer as the picture in place of the green arrow. Derek 2026-12-22: "maybe change
-- upgrade icon/menu to be "build" becaues it fits more of what it is now". Client only (UI/MenuIcons, HUD/Icons
-- BuildHouse); off by default
return { default = "off" }
