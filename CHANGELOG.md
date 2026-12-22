# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- TokyoNight red-only bloom shaders (`.config/ghostty/shaders/tokyonight-red-bloom-{h,v}.glsl`) generated from the Blade Runner bloom shaders by `.config/ghostty/shaders/make-tokyonight-red.mjs`, with `.config/ghostty/shaders/tokyonight-red-check.mjs` as the assert harness; `glowcheck.mjs` now reads backgrounds and tinted surfaces from the named shader and checks the horizontal and vertical copies for consistency

- Blade Runner theme for the starship prompt (`.config/starship_blade_runner.toml`), and `.config/starship.toml` becomes a symlink to the active variant rather than a file. The old prompt is renamed `starship_tokyo_night.toml`, which is what it always was, and joins `starship_gruvbox.toml` as a parked variant. Switching themes is now re-pointing one link, with no duplicated content and no change to `.zshrc`. The variant was built by substituting hex values over a copy, because the format strings carry nerd-font icons and powerline separators; the non-ASCII bytes of the copy are identical to the original's. TokyoNight stays active, so the prompt still matches tmux and Neovim; Blade Runner is parked beside gruvbox and is one `ln -sfn` away
- Blade Runner colour scheme for Ghostty, from `alibi85/blade-runner.nvim`. `.config/ghostty/themes/blade-runner` carries the palette and `.config/ghostty/shaders/blade-runner-bloom-{h,v}.glsl` the optional two-pass bloom, both copied unmodified from the upstream `extras/`. The shader is enabled, which is why `font-thicken` is now `true` and `window-colorspace = display-p3` is set: Ghostty's default `srgb` remaps the `#141A28` background the shader keys off, so without it nothing glows. `.tmux.conf` already passes truecolor through, so the exact hex values reach the shader. Nothing glows in practice, though: Neovim and tmux were both reverted to TokyoNight before any release, and their pane backgrounds cover the `#141A28` the shader tests for. The shader is enabled and inert
- README section for Ghostty, recording the four conditions the bloom shader needs and how to turn it off without losing the palette. The fourth is about tmux and is unmet: `window-style` and `window-active-style` paint every pane over the `#141A28` the shader tests for. Meeting it needs `window-active-style` set to `fg=terminal,bg=terminal`, and `terminal` rather than `default`, since `default` means inherit `window-style`
- Journal entry for 2026-12-14
- Atuin daemon and thread capture (`.config/atuin/config.toml`): `[daemon] enabled`/`autostart` and `[threads] capture`, so Claude Code sessions are recorded as synced threads and `atuin resume` can search, resume and fork them across machines
- README section for atuin, naming the Nix files that own the binary and the Claude Code link
- Claude skill `humanize` (`.claude/skills/humanize/`): removes the signs of AI writing in four passes. `unslop.py` does the deterministic half — Unicode normalisation, per-vendor paste residue (`contentReference[oaicite:1]`, `[cite: 1]`, `grok_card`, DeepSeek lenticular brackets), unfilled placeholder brackets, and `utm_source=chatgpt.com`/`referrer=grok.com` on cited URLs. `SKILL.md` holds the rhetoric, syntax, diction and formatting passes, then hands the result to `ste_writing`. Reports by default and edits only under `--write`; never rewrites em or en dashes, and keeps U+200C/U+200D on non-Latin lines where they are letters. `disable-model-invocation`, so it runs only on `/humanize`
- Tests for `unslop.py` (`utils/test_unslop.py`): 38 checks covering the character tables, residue false positives, code and front-matter protection, non-Latin joiners, the unclosed-fence warning, idempotence and every CLI exit code. In `utils/` because `.stow-local-ignore` keeps that directory out of the link set
- Journal entries for 2026-11-28
- Claude command `/workflow` (`.claude/commands/workflow.md`): the six-phase PM / plan / QA / build / review process, moved out of the always-loaded `CLAUDE.md` so it costs nothing until it is asked for. Every agent it names is a registered `subagent_type`, because resolution is strict and an invented role fails outright with `Agent type '<name>' not found`. Carries `disable-model-invocation`, so it runs only when the user types it
- Claude skill `coding-standards` (`.claude/skills/coding-standards/SKILL.md`): the Unix philosophy, implementation style, Python conventions and git branch naming, lifted out of `CLAUDE.md` into a description-triggered skill. One file rather than the project-local `CLAUDE.md` files that were never going to be written
- Journal entry for 2026-11-29

### Changed

- Ghostty theme set to the local `tokyonight_night` theme instead of `blade-runner`, with the `custom-shader` lines pointed at the generated `tokyonight-red-bloom-{h,v}.glsl` pair
- tmux `window-style` inactive pane background changed from `#141622` to `#16161e` so inactive panes use a TokyoNight background the bloom shader classifies as `BG1`
- tmux `popup-style` and `window-style` foregrounds moved off the 256-colour indices `colour255` and `colour245` onto the TokyoNight Night values `#c0caf5` and `#565f89`. Every colour in `.tmux.conf` is now a TokyoNight Night hex except `#24293b`, which is kept deliberately: it is one digit from TokyoNight Storm's `#24283b` and the lualine theme in `.config/nvim/lua/plugins/extras/ui/statusline/tokyonight_tmux.lua` matches it, so the status bar and the Neovim statusline stay identical
- `.config/starship.toml` symlink repointed from `starship_blade_runner.toml` to `starship_tokyo_night.toml`
- Neovim and tmux were moved to Blade Runner and then moved back to TokyoNight Night, so the net change to both is nothing. `alibi85/blade-runner.nvim` is not installed and `.config/nvim/lazy-lock.json` carries no entry for it; `.tmux.conf` is byte-for-byte its pre-Blade-Runner self. Ghostty alone keeps the palette. Two findings from the attempt are worth keeping, and both are in the journal for 2026-12-14. First, `extras/tmux/blade-runner.tmux` cannot recolour this status bar on its own, because the bar carries its colours inline in `status-left`, `status-right` and the `window-status-*` formats, where an inline `#[fg=...]` beats `status-style` and `window-status-current-style`. Second, a tmux style's `default` means the default colour, which for `window-active-style` is whatever `window-style` holds; `terminal` is the separate keyword for the terminal's own colour, and only `terminal` lets the Ghostty bloom shader see the background it keys off
- Claude skill `humanize`, after an `llm_council` review. `unslop.py`: stop mapping primes (`′ ″`) onto quotes, which corrupted coordinates and collapsed CSV rows; keep the pattern off Markdown link labels, the word `attached_file` and `INSERT_OR_REPLACE`; treat YAML front matter and double-backtick spans as code; gate `--write` behind a prose-suffix allowlist, so it no longer rewrites `.py`, `.csv` or `.json`; warn on an unclosed code fence instead of reporting the rest of the file clean; skip an unreadable file instead of aborting the batch; exit codes now mean `0` clean, `1` findings or files changed, `2` a file could not be read, with report-only characters never gating. `SKILL.md`: "restore" superlatives and hedges becomes "keep", because inserting one invents a claim; the `ste_writing` handoff is removed, since its 20-word cap and semicolon ban reverse Passes 3 and 4 — the two skills are alternatives, not a pipeline; the run now ends by re-running `unslop.py --write`, because Passes 2 to 4 generate fresh prose the first run could not see
- Claude skill `llm_council` (`.claude/skills/llm_council/SKILL.md`): the grilling is amongst the members, never at the user. Council members may not call `AskUserQuestion`, which a subagent cannot use to reach anyone; only the Chairman may, after the final step. Process goes from three steps to four, adding an answers round where each member replies to the questions put to them and states where another member changed their mind
- Global `CLAUDE.md` (`.claude/CLAUDE.md`), after an `llm_council` review: 2058 words to 1187, 182 lines to 108. The review found one defect class behind most of the damage — the file stated mechanisms nobody had ever run. Four sites: `## DO NOT`'s stem promised approval for four actions `command-guard.sh` denies outright, so the model spent a turn asking for a permission that does not exist; three lines pointed at `grill-me`, `i-have-adhd` and `pick-ui-library`, all of which set `disable-model-invocation`, which blocks the Skill tool itself and forbids any workaround; the agent workflow named a supervisor, a Solutions Architect, a Developer and a QA agent, none of which resolve. `## DO NOT` becomes `## Approvals`, splitting *blocked and unapprovable* from *ask me first*, naming the enforcing file, forbidding edits to it, and putting ssh first in the ask list because it is the one item with no enforcement anywhere. Adds an intra-file precedence clause and the rule that caused the rest: do not state a mechanism that has not been run once. Fixes four dead references — the `templares/` typo, `AskUser` for `AskUserQuestion`, `` `journal/` `` as a command, and `~/$XDG_CONFIG` (the variable is unset, so the write-permission grant pointed at `~//nix`). Deduplicates the three-options rule, which was stated three times with two different totals, and bounds the startup git read, which said "all the commits" on a branch with 2032

### Removed

- tmux plugins `tmux-plugins/tmux-continuum` and its `@continuum-restore 'on'` (`.tmux.conf`). continuum fires `tmux-resurrect/scripts/save.sh` on a timer, and `save.sh` forks a `ps | grep | sed | cut` pipeline per pane through `save_command_strategies/ps.sh`. At 214 panes that is about 856 forks per save. The lock meant to stop saves overlapping does not work: `continuum_save.sh` line 32 launches the save with a trailing `&` and exits, and the `trap "rmdir $lockdir1" EXIT` releases the lock before the save it guards has started, so nothing serialises saves at all. One `ps -ao ppid,args` against the resulting 2397-entry process table took 8.65 to 10.11 seconds, so a save took about 32 minutes against a 15-minute interval and every save overlapped the next. The machine reached load average 393 on 12 cores, 2378 processes, and 8136 MB of 9216 MB of swap, which read as Ghostty rendering slowly. 183 orphaned savers had accumulated, the oldest 2 days and 8 hours old. Reaping them took load to 4.68 and processes to 934. tmux-resurrect stays, so saves are now manual with `prefix + Ctrl-s` and `prefix + Ctrl-r`, and sessions no longer restore by themselves

- tmux plugin `joshmedeski/tmux-nerd-font-window-name` (`.tmux.conf`). It shells out at 0.19 seconds per call measured at idle, against 0.00 seconds for `bash -c true`, and fires at the start and end of every command. Line 195 already sets the cheap `automatic-rename-format '#{b:pane_current_path}'`, but the plugin overwrote that at runtime, so editing line 195 had no effect. Removing the plugin restores the cheap format and window renaming still works, now at no cost. Window names become the directory basename rather than a nerd-font icon
- Global `CLAUDE.md` (`.claude/CLAUDE.md`). The rules move to `global/CLAUDE.md` in `hsteinshiromoto/ai`, which links them to `~/.claude/CLAUDE.md` from the Nix store, so they now sit in the same repository as the skills, personas, commands and templates they govern. This repository held the last piece of that configuration.

  A `/grill-me` interview on `ai` found the line that forced the move: the agent workflow told Claude to spawn `plan-evaluator` before building and `build-evaluator` after, and both agents were deleted on 2026-12-03, in the same sentence that warns an unknown `subagent_type` fails outright. That is the defect class the earlier `llm_council` review named — a stated mechanism nobody had run. The strict-names warning survives and `/workflow` owns the gates.

  The store link is read-only, so `/reflect` can no longer append here. Global learnings go to `~/.claude/rules/*.md`, which Nix does not manage.

  `.claude/` keeps `settings.local.json` and `workflows/`. Only `CLAUDE.md` leaves. The root `CLAUDE.md` of this repository is unrelated and stays.

- Claude templates `ProductRequirementsDocument.md`, `PLAN.md` and `DesignThinkingTeam.md` (`.claude/templates/`): moved without change to `templates/` in `hsteinshiromoto/ai`, which owns them now and links them into `~/.claude/templates/`. The path stays the same, so `/workflow` and `design-thinking-facilitator` keep working. The `.claude/templates/agents` symlink stays, so the Notes vault still shows the agent definitions. `design_thinking_facilitator.md` now names the new source of its template

## [3.1.0] - 2026-09-06

### Added

- Claude skill `graphify`: turns any input into a knowledge graph (`.claude/skills/graphify/`)
- Claude skill `ste_writing`: rewrites prose into ASD-STE100 Simplified Technical English (`.claude/skills/ste_writing/`)
- Claude workflow `debug-ticket` (`.claude/workflows/debug-ticket.js`): triage of a JIRA bug, AWS SSO login, CloudWatch log query, and a read-only GitLab investigation that writes `reports/<TICKET>-root-cause.md`
- `.claude/workflows/README.md`: how to run the workflows and how to stow the directory
- CLAUDE.md sections: Unix Philosophy, commit and journal conventions, secrets and sensitive files, and a rule to read official docs before you use a third-party API or config syntax
- Espanso matches `.config/espanso/match/dates.yml`: an offset such as `-18d` or `+2w` expands to a date, in the format of Obsidian, bash, PowerShell, Python, or JavaScript
- Neovim dashboard script `.config/nvim/scripts/tuxedo-dashboard.sh`: renders the tuxedo task list from `todo.txt` in the tuxedo TUI colors
- Tokyo Night themes for atuin (`.config/atuin/themes/tokyonight.toml`), bat, and kitty (`.config/kitty/tokyonight_night.conf`)
- Journal entries for 2026-08-12, 2026-08-13, and 2026-08-14

### Changed

- Neovim dashboard: the Tasks pane replaces the Projects and Git Status panes. The pane shows only when `todo.txt` exists.
- Tokyo Night theme applied to atuin, bat, btop, kitty, code-server, and VS Code
- Vim: Tokyo Night replaces gruvbox, with `termguicolors` and a matching lightline theme
- Tmux: `allow-passthrough on`, plus `COLORTERM` and `TERM_PROGRAM` set for terminal image rendering
- Lazygit: the `pagers` key becomes `diffRenderers` to match the current schema
- Neovim plugin versions updated in `lazy-lock.json`
- New AWS and git permissions in `.claude/settings.local.json`

## [3.0.1] - 2026-07-06

### Added

- AI configuration: OpenCode (`opencode.json`, agents, commands, skills)
- Serena AI project configuration (`.serena/project.yml`)
- Neovim plugins: csvview, hypersonic, tuxedo, quickbuf, filemention, obsidian_tasks, ensure.nvim, television, aws, sql, dictionary, rooter, atone, cloak, calendar, nvim-json, stay-centered, claudecode, mini.identscope, mini.snippets
- Television fuzzy finder configuration with 20+ channels (ssh, docker, aws, env, systemd, nix, etc.)
- Tmuxinator configs for hledger and website
- Hammerspoon config for universal mic-mute toggle
- Karabiner complex modifications (earpod controls, mic mute, control-key tap/hold)
- Espanso matches: git, obsidian, typo fixes, UUID generator, docker naming
- Python snippets (UUID validation, AnyPath, sorted_data, project_root, argparse)
- Eza theme (tokyonight)
- Amnesia config for terminal session persistence
- Stow configuration (`.stowrc`, `.stow-local-ignore`)
- Claude/OpenCode skills: code-reviewer, explain-code, journal, sanity-check, JIRA, MR, MR-review
- Claude/OpenCode commands: release, check-prompt, summarize-meeting, git
- Claude/OpenCode agents: product-manager, build-evaluator, e2e-evaluator, plan-evaluator
- Claude handover hook script
- GitHub Copilot inference profile
- Tree-sitter update Makefile target

### Changed

- Migrated Claude Code settings to OpenCode configuration
- Espanso config moved from `macos/Library/Application Support/espanso` to `.config/espanso`
- Removed home-manager nix configs
- Neovim theme switched to tokyonight (colorscheme, lualine, tmux integration)
- Tmux config: new keybindings (tv/sesh integration, lazygit popup), tokyonight theme, statusline sync
- Starship prompt: tokyonight theme, nixos symbol, cargo path integration
- Ghostty: tokyonight theme, JetBrains Mono font
- Lazygit: tokyonight theme, auto-refresh disabled
- Bat theme set to tokyonight
- Yazi: tokyonight flavor, updated theme.toml
- CLiG/OpenCode/Serena agent workflow improvements
- Neovim LSP: pyright auto-detect venv, markdown-oxide replaces marksman, lua_ls settings
- Zsh: nvim alias, terminfo, nix_template alias

### Fixed

- Tree-sitter startup issues and broken parsers (noice cmdline, snake parser)
- Tmux duplicated config and lazygit popup fetching
- SSH agent socket forwarding
- Neovim swap files, calendar loading, snacks explorer nerdfont glyphs
- Ghostty missing ligature setting
- Python LSP (ruff startup)
- MCP socket latest-instance preference

### Removed

- Smartmotions.nvim, flash.nvim, harpoon, indent-blankline, goto_preview
- Yazi tmux popups (crash workaround)
- teams-mute.applescript (replaced by Hammerspoon/Karabiner)
- Rocks.nvim dependency
- `home-manager/` nix configuration directory
- Settings.json from .claude (migrated to opencode.json)

## v2.6.0

- Move installation to nix flake in the nix/ repo.
- Remove few nvim plugins.
- Install tmux plugins

## v2.5.1

See link: https://github.com/hsteinshiromoto/dotfiles.linux/pull/4#issuecomment-2571546170

## v2.5.0

See link: https://github.com/hsteinshiromoto/dotfiles.linux/pull/3#issuecomment-2570734306


## v2.1.0

### Added

Plugin Integrations:
- Added nvim-ufo for enhanced folding capabilities with dependencies on `promise-async` and `nvim-lspconfig`.
- Integrated `statuscol.nvim` for customizable status columns.
- Added `gitsigns.nvim` for Git integration with custom signs and line number highlighting.
- Included `fold-preview.nvim` for fold preview functionality.
- Added `todo-comments.nvim` for managing and navigating TODO comments.
- Integrated `lazygit.nvim` for Git management within Neovim.
- Added `tabout.nvim` for enhanced tab navigation.
- Integrated `neogen` for code documentation generation.
- Added `knap` for previewing markdown and LaTeX documents.

### Changed

Configuration Enhancements:
- Updated `statuscol.nvim` configuration to include segments for fold functions, git signs, and absolute line numbers.
- Modified `gitsigns.nvima configuration to include custom icons and enable line number highlighting.
- Updated `nvim-ufo` settings for fold column and level management.
- Enhanced `lualine.nvim` setup with custom components and icons.

### Fixed

Bug Fixes:
- Addressed issues with `statuscol.nvim` related to diagnostic signs.
- Resolved flickering issue with `lualine.nvim` when using components.git_repo.

### Removed

Deprecated Plugins:
- Commented out the use of `line-number-change-mode.nvim` due to error messages and color unpredictability.

### Notes

Documentation:
- Added references and comments for better understanding and future improvements.
- Included TODOs for potential enhancements and investigations.
