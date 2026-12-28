# Top 10 fastest growing Claude skills in December (Instagram picture post)

- Creator: researchingai, posted about 2026-12-25, 11 pictures
- URL: https://www.instagram.com/p/DhYrO7lnhvV/
- Read: 2026-12-27 in Chrome on Derek's PC, view only: the caption and all 11 pictures. Issue 4720. Seven of the ten repos' front pages were read too, through web fetch summaries of stored copies from 2026-11-26 to 2026-12-26. Not opened this time: mattpocock/skills and obra/superpowers, which we judged before, and anthropics/skills. No skill file was read in full, and nothing was installed.
- Trust: low. A list that ends in "comment SKILLS". It ranks by new stars, which is not proof that a skill helps.
- **Its numbers do not hold up.** It gives Ponytail 186,000 stars, but the repo's own page already showed about 199,000 in a copy from 2026-11-26. Our notes of 2026-12-07 have higher counts than this post for Superpowers and Matt Pocock too.
- **One repo name looks wrong.** The post says `uixpro/ui-ux-pro-max`. The one we found is `nextlevelbuilder/ui-ux-pro-max-skill`. The post's address could not be opened to check, so never install from the names in a post.

## Verdict per skill
| Skill | Verdict | Us |
|---|---|---|
| 1. Matt Pocock Skills: plan, build, review | Skip | Judged on 2026-12-25 (`../2026-12-25/jensheitmann-four-repos-notes.md`): general web work |
| 2. Ponytail: write less code | **Take** one idea | See below. The skill itself is not needed |
| 3. Superpowers: plan, build, test, ship | Have it | Its debugging part became our skill `root-cause` (issue 4250). The rest is our spec, build, review, QA order |
| 4. UI UX Pro Max: styles, colours, fonts | Skip | Its 22 stacks are web, phone and desktop apps, no Roblox. Ours: `ui-review`, `roblox-gui`, `roblox-ui-genre-studs` |
| 5. Last 30 Days: what people say on Reddit, X, YouTube | Skip | Reddit and Hacker News work with no key. Instagram and TikTok work fully only with a paid key, and we install no reader tools (growth `CONTEXT.md`) |
| 6. Taste Skill: art direction for pages | Skip | It builds websites, not game screens |
| 7. Anthropic Skills: documents, slides, sheets | Have it | The document ones are already on Derek's account (`library/_shared/skills.md`) |
| 8. Humanizer: 26 signs of AI writing | Have it | Skill `unslop` covers the main ones. Two that do the same job would only cost more |
| 9. FFmpeg Skill: 41 video tools | Have it, mostly | Our cuts, speed ramps, sound and checks are in `library/areas/motion-fx/video-tools/` and `../../playbooks/video-edit-checks.md`. Look here first if we ever need silence cutting or word by word captions on footage |
| 10. Addy Osmani Agent Skills: 26 engineering guides | Skip | General web work, and our own guides cover the same steps. Skill `find-skills` can look there when one of ours is missing |

## What we take: look before you write
Ponytail's page has the agent ask, before new code: does this need to exist, is it already in the codebase, does the platform do it, and only then write the least that works. It never cuts checks on player input, saves, security or accessibility. Its own test says 53% less code; that is the maker's number, on web projects.

**The gap in our work:** neither `luau-conventions` nor the review list asked that question, and it shows. On main at 94eb2ec3, 21 files each have their own `screenWidth` and 20 of them do the same thing. Another 11 have their own `tapSize`. A fix to one copy does not reach the others: only the one in `QueueWindow.luau` keeps clear of a phone's notch (issue 2275).

- The question is now in `luau-conventions` section 9 and in `code-review-checklist` section 3.
- Issue 4800 puts the two functions in one place and checks the other windows on a notch phone.
