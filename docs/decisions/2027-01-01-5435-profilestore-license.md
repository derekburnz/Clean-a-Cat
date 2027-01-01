# 2027-01-01: ProfileStore is Apache-2.0, and its license text sits beside it (issue 5435)

- **Decided:** `games/clean-a-cat/src/server/Vendor/ProfileStore.LICENSE.md` holds the Apache License 2.0 text and a short note, as Trove and spr have their license files. `src/server/README.md` now names Apache-2.0. Line 2 of `ProfileStore.luau` still says "(MIT)" and stays untouched.
- **Why:** the ProfileStore repo's own `LICENSE` file and license label say Apache License 2.0. Our "Vendored from ... (MIT)" note was a mistake, and no copy of the license came with the file. Apache 2.0 asks that a copy of the license goes with every copy of the work. Found while saving the game to the asset library (issue 5432).
- **Why line 2 stays:** a vendored file is never edited (CLAUDE.md). The coordinator confirmed that on 2027-01-01. The license file says the note is wrong, and the note is put right the next time the whole file is replaced.
- **Not checked:** the text is the standard Apache 2.0 text, not a byte copy of that repo's file. The thread's GitHub access does not reach that repo.

Template: yes
