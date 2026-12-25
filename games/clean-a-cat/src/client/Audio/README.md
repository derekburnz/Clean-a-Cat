# Audio

Client-only sound. Cue ids, never asset ids, outside `Cues.luau`. Owner: Motion-FX-Agent (sound-designer).

| File | What |
|---|---|
| `init.luau` | SoundGroups (Music, Ambience, Sfx, Ui), pooled voices, play, loop, settings, music that alternates two tracks |
| `Cues.luau` | Every cue: ids, group, volume, pitch range, minGap, voices, preload. Mirrors `docs/audio/clean-a-cat/sound-list.md` |
| `WashMusic.luau` | The upbeat wash song while the wash view is up (switch washMusic, issue 4021) |
| `SoundTidy.luau` | Own helpers only, music after the saved settings, footsteps in the Sfx group, one click on Claim! (switch soundTidy, issue 4394) |
| `CueRules.luau` | Pure rules with specs (`tests/specs/CueRules.spec.luau`) |

`Controllers/AudioController.luau` plays cues on the moments from `Shared.Moments` (issue #3) and only listens.
Empty `ids` play nothing, so the game runs silent until files are uploaded under the game's owner.
