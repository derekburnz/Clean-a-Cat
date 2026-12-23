# Video agent skills (a GitHub repo of 15 Claude Code skills for short videos)

- Author: Melvynx (Melvyn, codelynx.dev). Repo: https://github.com/melvynx/video-agent-skills (MIT)
- Read: 2026-12-23, at commit 537c354 (2026-12-13). Read whole: the README, the skill pages for editing, short-editing, clips, publish, outliers and steal, and the reference pages for format, edit style, sound, hooks, script rules, humanize, AI tells, the viral gate and the rejected copies. Read in part: broll, music. Headings and a search for installers and network calls only: studio-setup, insta-audit, studio-script's own page, short-translate, codex-images, vox, youtube-editing and the engine code (about 1 MB of JavaScript). Issue 4113.
- Trust: one creator's working rules for videos where a person talks to camera, in French and English (DEV opinion). The pack is the free base of his paid course, and one skill exists only to sell it. His numbers for safe areas and loudness are his, not the apps' own. The "rejected copies" page is the most useful part: each rule there came from a real video someone turned down.

## Do not install it
The README says `npx skills add` or "paste the link and ask Claude to install". We did not, and nothing from it was run. Reasons:
- It is built around a person on camera. The engine cuts silences from a spoken take, frames a face and lays a paper board above it. Our videos are gameplay and drawn stories.
- Setup downloads about 0.6 GB (a Chromium, whisper.cpp and its speech model) and merges an allow list into `.claude/settings.json`.
- Three skills install Treg with a script piped into the shell (`curl ... | sh`). Treg is a paid outside service that connects social accounts, posts for you and reads other accounts' numbers. That is the same kind of tool as the paid scraping plugin we never use without Derek's OK.
- The engine calls ElevenLabs, OpenAI and Google when a key is present. Derek's call of 2026-11-24 is no ElevenLabs.
- The repo ships two ready built Mac programs (`engine/bin/darwin/faces`, `matte`), fonts and five sound files. None were copied.

## The 15 skills against us
| Skill | What it does | Us |
|---|---|---|
| editing | Picks which of the other skills fits the ask | Skip. Our routing is `AGENTS.md` and the growth guide |
| studio-setup | Installs tools, writes a voice page, sets a style, edits permissions | Skip |
| short-editing | A spoken take into a finished short with its own engine | Engine skipped. **Taken:** the still sheet loop, the sheet check, text sizes, the sound rule, the export check (`../../playbooks/video-edit-checks.md` sections 1 to 5) |
| steal | Measures another creator's edit with ffmpeg and copies the style | **Taken:** the measuring method, section 8. We measure to learn the format, never to copy art, sound or words |
| publish | Light export, cover, caption, title, then posts through Treg | **Taken:** cover, export and title checks, sections 4 to 6. Posting stays Buffer and Derek |
| outliers | Other accounts' reels over 3 times their own usual, turned into remake scripts | Have it (`../../playbooks/similar-content-study.md`). Taken: the date window, sponsored posts left out, a repeated hit over a lucky one, never compare two apps. Remake scripts that keep "the same sentences in the same order" are not taken: that is copying words |
| studio-script | A week of scripts, 22 hook shapes, a hook score, a humanize pass | Have it (`../../playbooks/instagram-posts.md` holds 26 shapes and a hook check; skill `unslop`). Taken: the hidden character check, section 6, and the rules under "What his data says" below |
| insta-audit | Reads your own reels' numbers through Treg | Have it by hand (`instagram-posts.md` section 6) |
| clips | A long video into several shorts | Skip for now, we have no long videos. Its test for a clip that stands alone (opens cold, one idea, ends clean, 20 to 60 s) is worth a look if Derek ever records a long play session |
| broll | A searchable library of your own clips | Not built. Idea kept in section 9: one text file with a line per take, searched before a new recording is asked for |
| youtube-editing | Screen plus camera recordings into a long YouTube video | Skip |
| short-translate | The same take in another language with a cloned voice | Skip (ElevenLabs, a cloned voice) |
| codex-images | Thumbnails made with Codex | Skip. Derek picks Claude or Gemini Flow for pictures |
| vox | One photo into a paper collage animation | Skip |
| pourquoi-acheter-editing-ia-pro | Sells the paid course | Skip |

## What his data says (his own counts, not checked by us)
From outliers scored against each account's usual views:
- **The topic decides first, the hook second, the structure third.** The same creator, voice and edit swings from 1 to 100 times usual on the topic alone.
- **The thing itself is on screen at 0 seconds** and named in the first sentence. A hook about the creator, or a vague group ("some tools"), stays at usual.
- **One specific in the hook:** a number or a big name.
- **Proof by 4 to 7 seconds.**
- **A second hook at 40 to 60% of the way through.** Ours says 60 to 70%.
- **Most hits run 25 to 40 seconds.** This matches our 25 to 40.
- **The ask at the end never makes the views.** It moves comments, not reach.
- **A hit is a recipe to repeat:** post it again inside two weeks with two or three new hooks before calling it luck.
- **Fresh beats evergreen:** the biggest hits rode something new that week.

These agree with our own study of 2026-12-23 (the first frame and the hook words mattered more than length). The one that is new to us is the repeat inside two weeks.

## Rules from his rejected copies
He copied another creator's style four times before one was kept. What the people watching turned down:
- A copy made from the frames alone: no sound design, no rhythm. Most of a style is the cutting and the sound.
- Zooms guessed instead of measured: far too many and too big.
- Small stickers floating in empty space, fades where the original cut hard, captions over the mouth.
- A click on every entrance ("unbearable"), and a riser before the first beat. Movement noise is never copied even when the original has it.
- A colour grade that copied the original and left skin grey. For us: never let a grade pull the cats' colours off.

## The engine, for the record
A Node script drives Chrome: each short is one `spec.js` file, every animation is a pure function of the time `t` (a page exposes `window.setT(t)` and is captured frame by frame, with a clear background for overlays), then ffmpeg mixes the sound. Our December simple videos already work the same way (a page, a shoot script, a mix script in the shared folder `work/3870-simple-videos/`), and it is the same idea as the HyperFrames trial row in `library/_shared/tools.md`. So there is nothing to gain from his engine, but his folder shape per video (script, source, output, post text, where it was published, one log) is a good model for moving ours into the repo.

## What it means for us
1. New playbook `../../playbooks/video-edit-checks.md`: the checks between a finished cut and Derek, and the ffmpeg measuring method. All commands were tried on a cloud thread.
2. Both packs' safe area numbers now sit side by side in `instagram-posts.md` section 4. They agree that our story captions near y 1480 are too low. That check on a real phone is still open.
3. Loudness differs between our tools (voice about -11 LUFS in the story kit, about -16 for the page video) and his -14 for every app. Worth one measured test, not a change on his word.
4. Two things worth their own `tools` issues: moving the December video scripts into the repo in the per video shape (done the same day: `../../videos/`, issue 4116), and a one file library of our takes.
