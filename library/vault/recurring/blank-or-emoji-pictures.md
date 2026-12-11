---
name: blank-or-emoji-pictures
description: Pictures show blank or as an emoji stand-in in game
tags: [vault, recurring, model, tools]
areas: [model, store-art, tools, ui]
match: ["blank picture", "emoji", "use permission", "group owned", "group-owned", "personal upload", "draws blank", "shows blank"]
---
# Pictures show blank or as an emoji stand-in in game

**Area:** model, tools

**Keeps happening:** A picture uploaded by a person, not the group, or without Use permission on the universe, or still waiting on its upload, draws blank or as the emoji stand-in. Placeholders hide it for days.

**Seen:** Issues 251, 1183, 1698, 2484, 2487, 2717; CLAUDE.md rule 18.

**Check:** Each new picture: group-owned upload through `upload-asset.yml`, id in code, `asset-permissions.yml` grant on dev (main pushes do it since PR 2723), then seen on dev. Check from Chrome: thumbnails.roblox.com/v1/assets for state and economy.roblox.com/v2/assets/<id>/details for owner. On live after promotion the grant needs Derek's OK.

**Who checks:** Author or Review-QA after the upload; Sync-Agent on dev.

**Why it matters:** The game is group owned (Creampuff Games).

Back to [checks](../checks.md) · [vault home](../README.md)
