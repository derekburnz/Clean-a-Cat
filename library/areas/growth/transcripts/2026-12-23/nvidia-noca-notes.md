# NVIDIA NOCA (a research toolkit for agents that use a computer)

- Author: NVIDIA. Repo: https://github.com/NVIDIA/NOCA (Apache 2.0). Paper: arXiv 2612.29645.
- Read: 2026-12-23, at commit 0807956: the README, `docs/architecture.md`, `agent/docs/architecture.md`, `agent/docs/guides/budgets-and-audit.md`, `SECURITY.md`. Not read: the Go and Python code, the paper, the hosted docs site. Nothing installed, none of its code run. Issue 4225.
- Which repo: Derek gave no link ("NOCA nvidias repo"). This is the only NVIDIA repo of that name and it came out this week, so it is very likely the one. The other "NVIDIA-NOCA" repos on GitHub are copies by strangers with no stars: never use those.
- Trust: official NVIDIA research code. Its own README calls it "an experimental toolkit for researchers". The benchmark scores are theirs, not checked by us.

## What it is
A program that lets an AI model click, type and browse on a separate Linux machine, with a locked box around the agent (NVIDIA OpenShell), an approval step before anything that changes the machine, and a full log of what it did. A planner makes steps, workers do them, a separate judge checks the result. It is for studying how to keep such an agent safe. It is not a way to run a team of coding threads, and it knows nothing about GitHub issues, PRs or reviews.

## Verdict: nothing to take
Our process is issues, threads, PRs, Review-QA and CI. NOCA does a different job (drive a desktop), and the one desktop we need driven is Roblox Studio on Derek's Windows PC, which it does not fit.

## Each claim against us
| Claim | Verdict | Why |
|---|---|---|
| "Run AI agents across multiple desktops from one terminal" | Skip | We run many threads already, in the cloud, one per issue. Our limit is one PC with Studio, not a lack of desktops. NOCA's machines are Linux (Multipass) and Studio runs only on Windows and Mac. Its bring-your-own-machine mode installs its own services on that machine over SSH; the docs read cover Linux only. Putting that on Derek's PC is an install we would not do without his say. |
| It can do desktop tasks no script can (88% on OSWorld 1.0, 44% on OSWorld 2.1) | Half true | The scores are with Claude Opus as the model. The skill is the model's, and our threads already have Claude's own computer use and browser on the PC, plus the Studio tools. The harder set is under half done in full, so it is not something to leave alone with a game. |
| Sandbox and approvals keep the agent in scope | Have it | Cloud threads are boxed with an allowed host list; the push guard (`tools/githooks/pre-push`), live publish needing the full check artifact and Derek's words, restarts needing fresh words (`CLAUDE.md` rule 17). |
| Keys never reach the agent (a router holds them) | Have it | Keys are GitHub secrets used only by Actions (`CLAUDE.md` rule 13). |
| Planner, workers and a separate judge; a model never marks its own work done | Have it | Spec, build, review, QA; Review-QA on every PR (`CLAUDE.md` rule 4, `library/vault/checks.md`). |
| Every action logged for later reading | Have it | Issues, PRs, Actions runs, `docs/decisions.md`. |
| Caps on steps and model requests per task | Skip | The cap is a setting inside their agent. We cannot set one on a thread. Our cost levers are small issues, the read budget (`library/_tools/readcost.py`) and model picks. |
| After a call that may or may not have changed something, look at the real state before going on | Have it | `flags.sh show` and `compare`, the compare after each live push; `merge-and-publish` says do not retry a failed publish blind. |

## Why not for Studio checks
The only gap near this is that Studio playtests need the PC. NOCA would not close it: no Windows target in the docs read, a second agent stack to install and keep, and a model driving Studio by screenshots is slower than the Studio tools we have. If this gap is worth work, the route is our own Studio tools and `library/areas/sync/studio-pc.md`, not this.

## Could not check
Whether the bring-your-own-machine mode works on Windows at all (not said in what was read). It would not change the verdict.
