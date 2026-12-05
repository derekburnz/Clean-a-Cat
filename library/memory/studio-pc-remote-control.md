---
name: studio-pc-remote-control
description: Which device entry to use when starting Remote Control for Studio; the project's default folder is on the laptop, not the Studio PC.
metadata:
  type: reference
  modified: 2026-11-28T23:20:24.293Z
---

The project's default approved folder (C:\Users\Derek\Downloads\Derek\roblox\clean-a-cat) is on LAPTOP-CPTIHNGV, not the Studio PC. Starting Remote Control with that folder lands on the laptop (happened 2026-11-28, stopped at once).

For Studio, start Remote Control on DESKTOP-DFOGFG7 using its "Downloads" entry from list_devices (pass that row's environment_id, not the default folder). That entry was not pre-approved on 2026-11-28, so Derek gets an approval card the first time. Game clone on the PC: C:\Users\Derek\Downloads\games\Clean-a-Cat.

**How to apply:** always check list_devices for the DESKTOP-DFOGFG7 row before start_remote_control. See [[studio-test-movement]].
