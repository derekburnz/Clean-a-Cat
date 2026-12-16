# Context Mode trial: skip (issue 3267, 2026-12-16)

**Verdict: skip. Do not install it for threads.** The code is safe to run, but it would cut the files our threads must read whole, and its own benchmark says it does not save tokens on small tasks, which is what a task thread is.

Context Mode (`github.com/mksglu/context-mode`, version 2.2.21, commit `1a9fab5`) is a Claude Code plugin: hooks that run before and after each tool call, a local tool server with nine `ctx_*` tools and one SQLite file per project under `~/.context-mode`. When a tool returns more than 4,096 bytes, the hook stores the whole output locally and hands the model a few short lines plus a search call to get the rest.

## License and safety (source read, not installed)

| Point | Finding |
|---|---|
| License | Elastic License 2.0, a source available license (GitHub shows NOASSERTION because it is not an open source license). Free to use at home and at work. Not allowed: selling it as a hosted service, touching its license key code, removing its notices. Using it would be fine for us. |
| Network | No telemetry found. The hook bundle (`hook.mjs`) imports only `fs`, `path`, `crypto`, `sqlite` and `child_process`, no network module. The tool server reaches the network only when asked: a page fetch for `ctx_index`, and a version check against the npm registry (git tags as fallback) when `ctx_doctor` runs. The CLI can run `npm i -g` and `gh issue create`, each only on the user's command. This matches the table in its README. |
| What it runs | `ctx_execute` runs any script as the user, with the user's files, network and environment. "Sandbox" only means the output stays out of the conversation. It is not a security boundary. |
| What it stores | Every tool output over 4,096 bytes, whole and in plain text, for up to 30 days (500 MB per project). On a cloud thread the container is thrown away. On Derek's PC it would keep a searchable copy of everything a thread printed, key values included if one were ever printed. |
| Supply | The plugin ships prebuilt bundles (the server is 2.2 MB). The checksums in `SHA256SUMS` match, but I did not rebuild the bundles from source, so the source read covers the bundles only as far as their imports and web addresses show. A pinned commit would be needed for real use. |
| Needs | Node 24.15 or newer. Cloud threads default to Node 22 (`/opt/node24` exists but is not first on `PATH`), so the hooks would fail and let everything through until the environment's setup script changes. That change is Derek's. |

## Trial (the shipped hook run by hand on our own outputs)

A plugin's hooks load when a session starts, so it cannot be switched on inside a running thread, and a thread's token counts are not readable from inside it. Instead the shipped `hook.mjs` was run with Node 24 on real tool results from this repo, with its data in a scratch folder. This shows exactly what a thread would have been given.

| Tool call | Real output | What the thread would get |
|---|---|---|
| Read `AGENTS.md` | 9,744 B | one heading, "Cut, stored whole" and a search call |
| `cat library/_shared/rules.md` | 12,360 B | two headings and a search call |
| `cat library/vault/checks.md` | 4,844 B | two headings and a search call |
| `git log --stat -40` | 21,808 B | about 100 B and a search call |
| Read `library/areas/model/CONTEXT.md` | 21,088 B | refused before it runs (over 16,384 B), told to use `ctx_execute` |
| `gh api` issue comment | 2,990 B | unchanged (under the limit) |
| prepush to a log file, `tail -n 40` of it | small | unchanged |

## Why skip

1. **It cuts what must be read whole.** `AGENTS.md`, `rules.md`, `checks.md` and seven of the nine area `CONTEXT.md` files are over 4,096 bytes. So are 491 of the 1,001 Luau files under `games/clean-a-cat/src`, and 120 of them are over the 16,384 byte limit where a plain Read is refused. A thread would see a heading where the rules or the code should be and would need extra search calls to get them back, or would act on a snippet. Only a Read with a line range and the Skill tool are let through whole.
2. **The limit cannot be changed.** The 4,096 byte trigger is a constant since their change `D-REPLACE-TRIGGER-CONST-1`. The old setting `CTX_REPLACE_TRIGGER_BYTES` is no longer read.
3. **Its own numbers say no saving for small tasks.** `bench/RESULTS.md` in their repo: on small tasks version 2 costs 5.7 percent more tokens than no plugin (about 2,000 tokens of tool descriptions and hook text in every session), and two of the three large task rows used more tokens (plus 29 and plus 74 percent) because the model spent extra turns on `ctx_*` calls. The 99 percent figure in the reel counts bytes of single outputs, not session tokens.
4. **We already keep the long output out.** Section 4 of `library/_shared/rules.md` sends prepush to a log file and reads only the result line, the UI gate and CI logs are read with `grep` on a file, and big library files are split under 4 KB where it matters (memory topics, one file per switch, code map lines).
5. **Setup cost.** It needs a cloud environment change (Node 24 first on `PATH`, the plugin enabled for the account), which is Derek's to make, for no measured gain.

## Look again if

- they make the trigger a setting, or add a way to let named paths through whole (then only logs over, say, 30 KB would be cut), and
- their benchmark shows session tokens going down on small tasks.

Until then the habit that saves the same tokens is free: send long output to a file and read only the lines you need.
