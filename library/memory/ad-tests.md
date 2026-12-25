---
name: ad-tests
description: Three ad test campaigns (SPA, CATS, STYLE), issue 4338: page, zips, old ads, Flow
---
- Derek 2026-12-24: "choose 3 different audience types that you're targeting and do 4 ads for each. 2 ads made by Claude ... And then 2 that we use Gemini's flow connector", "at least include all of the images we currently have". He sets the budget and starts the ads himself.
- Derek 2026-12-24 4:55 PM ET, after seeing the first 12: "instead of those 2 tub ones it should be these 2 images (no text if you want)" (the half muddy store cat and the store's bath cat), and about the two Claude STYLE ads (a room makeover, three dressed cats): "also redo these ones they suck make smth thjat looks good on homepage".
- State 2026-12-24 5:18 PM ET: new SPA and STYLE zips sent, CATS and the 6 Gemini ads unchanged. SPA 1 half muddy cat, 2 bath cat redrawn bigger and centered. STYLE 1 star cat (top hat, heart glasses), 2 one cat plain to fancy. Shared folder work/4338-ad-tests/{SPA,CATS,STYLE}-ads.zip, overview all-12-ads.jpg. Waiting on Derek: his verdict, then he uploads and starts them.
- The old game's Cat Spa Day ad (4:25 PM: "use the exact same ad for at least one of our slots") is OUT of the test since 4:55 PM.
- What he likes in an ad: one big cat, clean bright ground, one idea, no text. Not rooms, not rows of cats. Rough ideas at tile size among real Roblox tiles first.
- Plan and lessons in the repo: docs/growth/ad-test-2026-12-24.md (no money numbers). <!-- link to the private page with the budget left out (public repo) --> Named pictures and spares: work/4338-ad-tests/pictures/{SPA,CATS,STYLE}/.
- Old game's ads: Cat Spa Day had the best tap rate and its campaign the cheapest plays on record. Then a dark mystery cat, a cat to rescue. Busy rooms and many small cats lost. <!-- source of the old ad figures left out (public repo) -->
- Facts: Ads Manager has no interest targeting, so the picture picks the player. Up to 25 pictures a campaign, shown evenly. Plays can arrive 48 hours late. The live game page said Ages 16+ on 2026-12-24, so ads reach only 16 and over.

Gemini Flow tool on his PC (repo derekburnz/gemini-connector)
- Describe the cat in full words, never use reference_images: they do not reach Flow and the prompt goes out alone (issue 3 there). Working prompts: work/4338-ad-tests/flow-prompts.md. Eyes "in a frame" come back as glasses.
- One call at a time, about a minute, makes one Flow project per picture, saves to C:\Users\Derek\Downloads\images. Fetch with device_stage_files.
- about:blank tabs came from tool calls made while the sign-in window was still open: close that window, then call once. Fix is PR 2 there, merged; the copy on DESKTOP-DFOGFG7 was updated 2026-12-24 5:45 PM ET (uvx --refresh) but works only after the Claude app there is quit and reopened.
- Count legs, ears, eyes and tails on every Flow cat, small ones too. The first royal cat had two arms and four legs; it was redrawn sitting and the STYLE zip rebuilt 5:39 PM ET. In the prompt say "sits the way a real cat sits", "exactly four legs and no arms", and "no cross" on crowns.
- Tool results print his account email and project links: never copy those anywhere.
