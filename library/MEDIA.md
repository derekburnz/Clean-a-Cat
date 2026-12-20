# Library videos and big pictures

Videos, the other games' reference pictures and any file over 2 MB are not in git: they made every clone and every CI checkout of this repo about 500 MB bigger. They sit in the release [library-media](https://github.com/derekburnz/Clean-a-Cat/releases/tag/library-media), one zip per folder, made once (by a one-time workflow, since removed) from the old `derekburnz/Clean-a-Cat-Library` repo at its last commit (`2f847e5`, 2026-12-08, issue 2084). Each zip holds only that folder's files that are not in git, so unzipping it into the folder puts back the old folder whole. The same files are also in the project's shared folder under `coordinator/references/` and `motion-fx/`.

Get one folder back: `bash library/_tools/media.sh get <folder>`, for example `bash library/_tools/media.sh get coordinator/references/puppy-spa-2026-11-24`. `bash library/_tools/media.sh list` lists the zips.

New files: pictures under 2 MB may go in git under `library/`. Videos and anything bigger go in the project's shared folder (and, if they must outlive it, a new zip on this release, uploaded by a workflow: cloud threads cannot edit releases). Never over 95 MB.

Files from Derek's PC to the shared folder: the PC cannot write there and the app chat takes 30 MB at most, so the PC session runs `bash library/_tools/pc-inbox.sh send <file>` (the prerelease `pc-inbox`, files dropped after 7 days) and a cloud thread runs `bash library/_tools/pc-inbox.sh get <name> work/<issue>-<name>/`. Never put such files on `library-media`. The release is public: a private file is read from the PC by a cloud thread with its device folder tools instead.

| Folder | Zip | Files | Size |
|---|---|---|---|
| `library/areas/model/store-art/set-2/` | `areas__model__store-art__set-2.zip` | 1 | 2 MB |
| `library/areas/motion-fx/page-video-takes-2026-12-06-hd/` | `areas__motion-fx__page-video-takes-2026-12-06-hd.zip` | 2 | 12 MB |
| `library/areas/motion-fx/page-video-takes-2026-12-06/` | `areas__motion-fx__page-video-takes-2026-12-06.zip` | 4 | 5 MB |
| `library/areas/motion-fx/page-video-takes-2026-12-08/` | `areas__motion-fx__page-video-takes-2026-12-08.zip` | 13 | 163 MB |
| `library/areas/sync/studio-reports/5b0e7c3-2026-12-07/` | `areas__sync__studio-reports__5b0e7c3-2026-12-07.zip` | 1 | 2 MB |
| `library/coordinator/references/barber-simulator-2026-11-24/` | `coordinator__references__barber-simulator-2026-11-24.zip` | 13 | 24 MB |
| `library/coordinator/references/carry-hold-2026-11-24/` | `coordinator__references__carry-hold-2026-11-24.zip` | 1 | 1 MB |
| `library/coordinator/references/clean-everything-2026-11-24/` | `coordinator__references__clean-everything-2026-11-24.zip` | 8 | 17 MB |
| `library/coordinator/references/my-pet-salon-2026-11-24/` | `coordinator__references__my-pet-salon-2026-11-24.zip` | 28 | 35 MB |
| `library/coordinator/references/my-pet-salon-video-2026-11-25/` | `coordinator__references__my-pet-salon-video-2026-11-25.zip` | 10 | 138 MB |
| `library/coordinator/references/pet-store-tycoon-2026-11-24/` | `coordinator__references__pet-store-tycoon-2026-11-24.zip` | 14 | 12 MB |
| `library/coordinator/references/puppy-spa-2026-11-24/` | `coordinator__references__puppy-spa-2026-11-24.zip` | 8 | 7 MB |
| `library/coordinator/references/restaurant-tycoon-3-2026-11-24/` | `coordinator__references__restaurant-tycoon-3-2026-11-24.zip` | 20 | 33 MB |
| `library/coordinator/references/starter-pack-2026-11-25/` | `coordinator__references__starter-pack-2026-11-25.zip` | 1 | 1 MB |
| `library/coordinator/references/steal-a-horse-2026-11-24/` | `coordinator__references__steal-a-horse-2026-11-24.zip` | 5 | 15 MB |
