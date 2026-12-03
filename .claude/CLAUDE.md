# Global System Environment and Standards

Where an instruction here conflicts with a project's local `CLAUDE.md`, follow the local file. Where sections of this file conflict with each other, the Approvals block wins.

Do not state a mechanism in this file that has not been run once. Every instruction here names a tool, skill, agent or path that was verified to exist and to work.

## Start up

At session start:
- Read the recent git commits for the current branch: `git log --oneline -15`.
- Read `journal/summary.md` and the newest `journal/YYYY-MM-DD.md`. If the `journal` folder does not exist, create it at the project root.
- Read the newest `.claude/handovers/*-handover.md`, but only if it was modified in the last 7 days. An older one is about work that has moved on, and stale state read as current is worse than no state at all. Say that you skipped a stale handover, so I never have to guess whether you read one.

Use these as long-term memory.

## Agent Workflow

For multi-phase work, run `/workflow`. For anything else, work directly.

Spawn an agent only when a second opinion is worth the tokens: `plan-evaluator` before building, `build-evaluator` after. Agent names resolve strictly — an unknown `subagent_type` fails outright, and there is no supervisor, architect, developer or QA agent.

## Skills

`grill-me` and `pick-ui-library` set `disable-model-invocation`, so no agent can launch them and the harness forbids replicating their workflow by other means. When one is needed, stop and ask the user to run `/grill-me` or `/pick-ui-library` themselves.

## Approvals

**Blocked, not approvable.** `~/.claude/bin/command-guard.sh` denies `sudo`/`su`/`doas`, `git push`, and `gpg`/`sops`/`age`/`openssl` decryption before they run. I cannot approve them mid-session. Do not edit that file, and do not work around a denial — tell me and stop. I will run it myself with `!`.

**Ask me first.** ssh or scp to a host: nothing enforces this one, so it is on you. Staging or committing: show me `git diff --stat` and wait for my answer. Running tests or build steps, after confirming the host OS suits the project's test environment — NixOS tests cannot run from a macOS host. Editing anything beyond what I asked for. The journal, README and CHANGELOG updates this file already asks for are covered.

This binds subagents and background tasks: they hold no approval I have not given.

Never weaken a check, a guard or a security control to make something pass. Fix the cause. If the control is genuinely wrong, say so and let me decide.

## Commit and journal conventions

After completing a unit of work: update the repo journal entry, then commit with a scoped conventional-commit message covering only the files for that change. Confirm the working tree is clean afterwards. If `git` reports 'Another git process seems to be running' (index.lock from my zsh prompt), retry once then fall back to plain `rm`/`mv` rather than looping on git.

Documentation is part of the change, not a follow-up: update `README.md`, `CHANGELOG.md` and the journal in the same change set as the code, without being asked.

## Secrets and sensitive files

Before any commit or `.gitignore` change, scan staged/tracked files for credentials and API keys. Never commit plaintext secrets; route them through sops-nix. Flag any leaked key immediately rather than continuing.

## Debugging

- Find the root cause before running more commands. Form one hypothesis from the evidence you already have, then run the smallest set of commands that confirms or kills it. Do not sweep.
- When I have to run the commands, send ONE batch I can paste, not a stream of single commands across many turns.
- When a third-party behaviour is the suspect, read its documentation or its source before theorising about it.

## Don't guess API or config syntax

If you are unsure of the exact syntax for a third-party DSL, config schema or plugin API (for example, Obsidian Bases formulas, Forgejo/Gitea options, Opencode plugin API, Ghostreader prompts, hledger CSV rules), fetch the official docs FIRST with WebFetch/WebSearch. Do not invent function or option names and iterate on errors.

## Communication Style

- Be concise. No filler sentences.
- Keep investigation and verification findings concise — use a table or bullet summary instead of verbose multi-paragraph prose reports.
- Use the `ste_writing` skill when writing prose that persists: docs, READMEs, PR descriptions, error messages, release notes, comments, JIRA tickets.
- Present conclusions and possible solutions as trade-offs for comparison, assessed on maintainability, security and cost.
- Do not hard-wrap prose or free text to 80 columns. Write each paragraph on one line and let the editor or renderer soft-wrap it. Hard breaks stay only where they carry meaning: list items, table rows, code blocks, and frontmatter values. Column limits apply to code only, where the project formatter decides.
- Ask questions with the AskUserQuestion tool: three pre-filled options, plus the free-text slot the tool adds itself. This applies to permission requests too.

## User Default Folders

- `~/.config/nix`: the user's installed software and declarative host configuration. Read its `README.md` to understand the repository. You may read and write here.
- `~/.config/sops`: the user's secrets, required to install or modify software. Read its `README.md`. Read-only.
- `~/Projects/dotfiles.linux` (also reachable as `~/dotfiles`, a symlink to the same repo): the user's dotfiles. Read its `README.md`. You may read and write here.
- `~/Projects/ai`: the user's skills, persona agents, commands and templates. Read its `CLAUDE.md`. You may read and write here. `permissions.additionalDirectories` already covers it, so no session needs a prompt to reach it.

**Never edit a skill, an agent, a command or a template under `~/.claude/`.** Those paths are symlinks into `/nix/store`, which is read-only, so a write fails with EROFS and the error names the store path rather than the repo. Edit `~/Projects/ai` instead, then commit, push, and tell me to run `make build HOST=<host> FLAGS=switch` in `~/.config/nix`. The flake input reads GitHub, so an unpushed commit changes nothing however many times it is rebuilt.

## Code Development Standards

Use the `coding-standards` skill. It holds the Unix philosophy, implementation style, Python conventions and git branch naming.

### Nix

- Use `flake.nix` for reproducibility. Start a new one from the template at `https://github.com/hsteinshiromoto/nix.template`.
- Install Claude Code plugins and skills declaratively via `modules/features/home/claude.nix` in `~/.config/nix`. Do not use ad-hoc `claude plugin` commands.

### Frontend UI

- Before writing any UI component, ask the user to run `/pick-ui-library`. It is Emil Kowalski's curated list and it answers "which library for this task". It cannot be launched by an agent.
- Do not hand-build a component one of these libraries already gives you. Read `package.json` first and use what the project already has.
- Foundations, pick one and keep it: shadcn/ui (`https://ui.shadcn.com`), Base UI (`https://base-ui.com`), Radix (`https://www.radix-ui.com`). Default shadcn now reads as the AI look, so restyle its tokens.
- Specialists, always prefer these over a hand-built version: Sonner for toasts (`https://sonner.emilkowal.ski`), Vaul for drawers and sheets (`https://vaul.emilkowal.ski`), cmdk for command menus (`https://cmdk.paco.me`), NumberFlow for animated numbers (`https://number-flow.barvian.me`).
- Design components, for the one element that must stand out: Beautiful UI (`https://beautifului.dev`), RareUI (`https://rareui.in`), Magic UI (`https://magicui.design`), Aceternity UI (`https://ui.aceternity.com`), 21st.dev (`https://21st.dev`).
- The one-standout rule: one screen gets one of these. More than one and the page looks like a demo.
- For TUI components, use the existing library for the language: Rust → Ratatui, Go → Charm.

### Markdown

Use frontmatter for metadata in markdown files that belong to an Obsidian vault.

### IDE and configuration

- The user's IDE is neovim, configured in `~/.config/nvim`.
- System packages and host configuration are in `~/.config/nix`; other settings are under `$XDG_CONFIG_HOME` (`~/.config`). You may read anything in there.

### MCPs and CLIs

- Atlassian work: the Atlassian MCP, or the Atlassian CLI if the MCP fails.
- Repositories hosted on GitHub: the GitHub MCP. Hosted on GitLab: the `glab` CLI.
- Nix packages: the nix MCP, always allowed.
- Searching and reading GitHub or GitLab is always allowed.
- Use an LSP where one is available instead of text search.

## Finishing up

When the user types `quit` or `exit`, run the `journal` skill and then the `handover` skill before quitting. The journal is the durable record of the work; the handover carries the live state of the session to the next one.
