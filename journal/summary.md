# Journal Summary

A running summary of changes to this repository, newest first.

## 2026-12-21
- **Selected text now inverts each cell, and the bloom shader haloes it for free.** `.config/ghostty/config` sets `selection-foreground = cell-background` and `selection-background = cell-foreground`, and `.tmux.conf` sets `copy-mode-selection-style "reverse"`, so a selected cell swaps its own two colours instead of taking a flat `#1858A8`. No shader change was needed: `classifyPixel` blooms any pixel on a ray from `#141A28` toward one of its 17 source colours and does not care whether that pixel is a thin glyph or a solid block, so an inverted magenta glyph becomes a magenta block at full coverage and glows. `glowcheck.mjs` was used to measure the limits rather than judge by eye: pink, red, cyan, green and gold halo, while the default foreground `#E8EEF5` is fast-rejected as near-neutral and all three palette blues — including the old `#1858A8` — sit on no ray at all, so selections over plain white text invert but do not glow. Making them glow was rejected, because per pixel the shader cannot tell a white selection block from an ordinary white glyph. tmux got the narrow `copy-mode-selection-style` rather than `mode-style`, which also paints menus and `choose-tree`. See [2026-12-21.md](2026-12-21.md).
## 2026-12-14

- **Ghostty and Neovim moved from TokyoNight to Blade Runner, with the optional GPU bloom shader on.** TokyoNight stays installed as `lazy = true` and no longer sets the colour scheme. Two `priority = 1000` specs both calling `vim.cmd.colorscheme` race each other. It stays in the list because the lualine theme falls back to it, so the statusline keeps its TokyoNight colours. `font-thicken` and `window-colorspace = display-p3` are now global Ghostty settings. The second one matters because `srgb` shifts the `#141A28` background the shader keys off. The shader only paints that exact colour. `window-style` and `window-active-style` in `.tmux.conf` give every pane a TokyoNight background, so shell panes will not glow or match the editor until those two lines go. See [2026-12-14.md](2026-12-14.md).

## 2026-12-04

- **The global `CLAUDE.md` moved to `hsteinshiromoto/ai`, and this repository no longer holds any Claude configuration but `settings.local.json` and `workflows/`.** A `/grill-me` interview on `ai` found that the agent workflow still told Claude to spawn `plan-evaluator` and `build-evaluator`, deleted on 2026-12-03, in the same sentence warning that an unknown `subagent_type` fails outright — the same "mechanism nobody ran" class the earlier `llm_council` review named. `~/.claude/CLAUDE.md` is now a Nix store link, so it is read-only and `/reflect` writes global learnings to `~/.claude/rules/*.md` instead. The removal, the restow and the rebuild had to be one step: a dangling symlink leaves a session with no rules at all. See [2026-12-04.md](2026-12-04.md).

## 2026-12-03

- **Claude templates moved to `hsteinshiromoto/ai`.** `ProductRequirementsDocument.md`, `PLAN.md` and `DesignThinkingTeam.md` left `.claude/templates/`. The ai repository links them into `~/.claude/templates/`, so `/workflow` and `design-thinking-facilitator` read the same path as before. The `agents` symlink stays for the Notes vault. See [2026-12-03.md](2026-12-03.md).

## 2026-11-25

- **tmux popups got their colours pinned, because tmux 3.8 started supplying its own.** A `display-popup` on mbp2025 came up a pale grey that matched nothing else, while the same popup elsewhere took the pane background, on identical config. `tmux show -g popup-style` on mbp2025 reported `bg=themedarkgrey,fg=themewhite`, a string that appears in no config file: recent tmux ships a built-in theme and writes its `popup-style` default in those named colours, where tmux 3.2 left the option empty and let the popup inherit the pane. `.tmux.conf` now pins `popup-style`, `popup-border-style` and `popup-border-lines`, so no tmux version or future default theme can move them again. See [2026-11-25.md](2026-11-25.md).

## 2026-11-24

- **superfile's copy, cut and paste moved onto the vim keys.** `.config/superfile/hotkeys.toml` binds `copy_items` to `y`, `cut_items` to `d` and `paste_items` to `p`, keeping `ctrl+c`, `ctrl+x`, `ctrl+v` and `ctrl+w` as second bindings, so `d` then `p` moves a file. `focus_on_process_bar` had to give up `p` and takes `b`, because superfile does not check for conflicts and a double-bound key silently runs only one action. `delete_items` is untouched, so `d` never deletes. Host-local: `programs.superfile.hotkeys` in `~/.config/nix` is still empty, and setting it would overwrite the file. See [2026-11-24.md](2026-11-24.md).

## 2026-11-17

- **The Neovim dashboard quote moved to the bottom and is centred on the whole dashboard.** The `fortune -s` section in `.config/nvim/lua/plugins/snacks.lua` is no longer a `terminal` section: `ttl = 0` meant the live terminal was always shown, with its cursor block and the `[Process exited 0]` line. It now reads `fortune -s | fold -s -w 60` once per session and claims blank rows that a `render` callback fills in, which is the only way to centre on the full dashboard width. Snacks aligns a section inside its own pane column, and its one re-centring rule, for lines wider than a pane, clamps below about 185 columns. Measured exact at 200, 150, 124 and 100 columns. See [2026-11-17.md](2026-11-17.md).

- **CLAUDE.md gained the rules /insights found missing.** `.claude/CLAUDE.md` now requires `git diff --stat` and an answer before staging or committing, binds that rule to subagents and background tasks, treats `README.md`/`CHANGELOG.md`/journal as part of the change set, and states that `grill-me` runs through AskUserQuestion. The repository `CLAUDE.md` no longer teaches the stow bug from 2026-11-16: it says `make stow`, never a hand-made symlink, never `stow` without `--target="$HOME"`. `~/.config/nix/CLAUDE.md` bans imperative installs. See [2026-11-17.md](2026-11-17.md).

## 2026-11-13

- **Zsh vi mode now drives the terminal cursor shape.** `.zshrc` gained a `zle-keymap-select` widget that prints DECSCUSR escapes for the current `$KEYMAP` (beam `\e[6 q` in insert, block `\e[2 q` in normal, visual and operator-pending, underline `\e[4 q` in replace), a `zle-line-init` widget that resets to a beam each prompt, and a `preexec` hook that hands a block to external commands. This mirrors Neovim's default `guicursor`. No terminal or tmux change was needed: Ghostty's terminfo already defines `Ss`/`Se`, tmux already reported `cstyle` in `client_termfeatures`, and `shell-integration-features = no-cursor` was already set. The widget must sit before `starship init zsh` at `.zshrc:474`, because Starship wraps a pre-existing `zle-keymap-select` but overrides one defined after it. See [2026-11-13.md](2026-11-13.md).

## 2026-11-05

- **Added a design-thinking agent team.** `.claude/templates/DesignThinkingTeam.md`
  orchestrates the d.school 5 stages through Claude Code subagents (lite tier
  default, stage gates, EVIDENCE/SIMULATED/ASSUMPTION labelling, no "ship" on
  simulated evidence). `.claude/agents/design_thinking_facilitator.md` makes it
  spawnable; `.claude/templates/agents` symlinks the agent definitions into the
  Notes vault. See [2026-11-05.md](2026-11-05.md).

## 2026-10-20

- **Brought opencode to skill parity with Claude Code; the MCP parity already
  existed.** `render.nix` fans one MCP set out to `~/.mcp.json` (Claude, plain
  only), `~/.cursor/mcp.json` and the SOPS-rendered opencode.json (everything,
  plus opencode-only servers), so opencode already had a superset — no MCP
  change. opencode silently drops skills whose frontmatter lacks `name:`, which
  is why `jira`, `mr` and `mr_review` never appeared there; each file gained one
  `name:` line (`mr_review` → `mr-review`, hyphen per opencode's naming rule,
  folder mismatch tolerated as with `sanity_check`/`sanity-check`). The
  current config schema (checked live) deprecated `skills.paths` in favour of a
  plain string array, so `render.nix` `opencodeJsonContent` gained
  `skills = [ "~/.claude/marketplaces/obsidian-skills/skills" ]` — six kepano
  skills, reusing the clone `claude.nix` already maintains; ponytail,
  claude-reflect and replica were scoped out as hook-dependent or unrequested,
  and `$ARGUMENTS` command wrappers were declined. Sanity check: no Makefile
  test target; `nix-instantiate --parse` passed and all four edits were read
  back. Needs `home-manager switch` plus an opencode restart. Cross-repo:
  `~/.config/nix/modules/features/home/mcp/render.nix`. See
  [2026-10-20.md](2026-10-20.md).

## 2026-10-19

Ghostty was slow to open a pane and laggy to type in. The terminal was not at
fault. An interactive zsh took 5.94-8.46 s, and a `zsh -i -x` trace put 8.9 s of
9.9 s inside `compinit`, `compdump` and `compdef`. `compinit` threw away
`~/.zcompdump` and rebuilt it on every single shell, because the cache check
compares two counts of the same files that can never agree while `$fpath` holds
duplicates: `compdump:26` counts the raw `$fpath`, `compaudit:62` counts a
de-duplicated copy declared at `compaudit:45`. `$fpath` held 44 entries for 19
unique directories, because nix-darwin's generated `/etc/zshenv` prepends three
directories per `$NIX_PROFILES` entry, its guard variable is not exported, and
zsh exports the array as `FPATH`. Ghostty starts a shell, that starts tmux, and
tmux starts a login shell, so the list grew three times. A new `~/.zshenv` with
`typeset -U path fpath` fixes it. The file must be `.zshenv`, not `.zshrc`: zsh
reads `/etc/zshrc` first and nix-darwin runs its own `compinit` there. Startup
fell to 0.51-0.63 s, user CPU from 0.50 s to 0.09 s, system CPU from 0.67 s to
0.08 s, and the `.zcompdump` modification time stopped moving. Completion still
loads 2020 entries. Five stale `.zcompdump.<host>.<pid>` files were deleted.
- **The first explanation of the typing lag was wrong, and the correction changed
  the fix.** The claim was that atuin's suggestion query blocked keystrokes.
  zsh-autosuggestions already enables async itself on zsh 5.0.8 and later
  (`zsh-autosuggestions.zsh:862`). The real cost is that
  `_zsh_autosuggest_async_request` sends `kill -TERM`, forks this fully loaded
  shell, and blocks on `read` for the child PID on every keystroke. The query is
  off-thread. The fork is not. `ZSH_AUTOSUGGEST_STRATEGY=(history)` now follows
  `atuin init`, measured at 2.83 ms against 20.97 ms. Atuin keeps Ctrl-R.
- **`ZSH_AUTOSUGGEST_MANUAL_REBIND=1` was the bigger of the three plugin
  settings.** It makes `_zsh_autosuggest_start` call
  `add-zsh-hook -d precmd _zsh_autosuggest_start` and remove itself instead of
  re-binding widgets every prompt, worth 8.49 ms per prompt. The prompt chain
  fell from about 15 ms to about 6.3 ms. All three settings precede the zgenom
  `source` line, because the plugin reads them at load time.
- **Loose ends.** `zoxide init` moved after `atuin init`, which stops its startup
  warning reaching stderr on every shell. `__zgenom_autoupdate_background` still
  burns 4.55 ms per prompt checking a seven-day timer and was left alone. The
  rendering half of the report is unanswered: keystroke latency in a real
  terminal cannot be measured from a subprocess with no controlling TTY.

## 2026-10-10

Wide markdown tables now fit the window. `render-markdown.nvim` 8.14.0 added
`pipe_table.wrap`, which wraps each cell over several virtual lines and keeps the
columns aligned. The repo pinned 8.13.0, one release behind, so no amount of
configuration could have reached the option and a new plugin would have
duplicated it. The pin moved to `245956d` and `pipe_table` is now explicit in
`.config/nvim/lua/plugins/extras/lang/markdown.lua`. Two faults turned up on the
way. The spec set both `opts` and a zero-argument `config` function, and
lazy.nvim runs `setup(opts)` only when no `config` exists, so `file_types` never
reached the plugin and Avante buffers went unrendered. The fitted table also lost
its right border, because the `H1` to `H6` heading signs widen the gutter and
`signcolumn = "auto"` widens it after the plugin measures the window
(`lib/env.lua:262`), which left 83 columns drawn into 81. Pinning the gutter
through `win_options.signcolumn.rendered` fixes it, since window options are
applied before the parse (`core/ui.lua:104`). One limitation stays and cannot be
fixed by any plugin: the cursor on a wrapped row brings the raw line back,
because a virtual line cannot hold the cursor (issue 692, closed as not planned).
Obsidian vaults are untouched, so tables there are still unrendered. Separately,
`lazy-lock.json` is out of step with the installed versions of 24 other plugins,
and that still needs a decision. See [2026-10-10.md](2026-10-10.md).

## 2026-10-04

Retriggered `.config/espanso/match/obsidian.yml`. The ten `[[today]]`-style matches became
23 matches behind `;` short codes, each with a longer alias, and now covering weekly,
monthly, quarterly and yearly notes as well as daily. A bracketed trigger cannot be typed
cleanly in Obsidian, because `[[` auto-inserts `]]` and opens the link suggester. Two
espanso behaviours shaped the result and were read out of the source rather than assumed:
`word: true` sets `right_word`, which fires only once a separator arrives **after** the
trigger (`espanso-match/src/rolling/matcher.rs`), so `;td` would have waited for the space
bar — dropping it also matches `match/git.yml`; and espanso expands the shorter of two
prefix-sharing triggers eagerly (espanso#178), which is a hard constraint, and which is why
`;month` cannot exist alongside `;mon`. All 59 triggers across the three match files were
checked for prefix collisions mechanically. The ten inline `date -v` calls collapsed into
`.config/espanso/scripts/obsidian_date.py`, stdlib-only and 3.9-compatible because the
LaunchAgent `PATH` reaches only `/usr/bin/python3`. `date -v` is BSD-only and `date -d` is
GNU-only, so neither can live in a repo that stows to both. The resolver also fixes a real
bug: BSD `date -v+mon` returns today on a Monday, so `[[next monday]]` linked to the note
you were already in. 33 doctests run via a new `make espanso-test`. Separately, `dates.yml`
was found to be broken in six ways and espanso logs a regex error for it at every start
(`(?p<` with a lowercase p); left alone as out of scope. See [2026-10-04.md](2026-10-04.md).

## 2026-10-02

Runtime pinentry switching in `.zshrc`: `ykt` (terminal), `ykg` (GUI), `ykd` (drop the
override), `ykp` (report). One function, `_pinentry_set`, writes a single
`pinentry-program` line to `~/.gnupg/gpg-agent.conf` and runs `gpgconf --reload
gpg-agent`. Two facts from `agent/gpg-agent.c` make it work and were read rather than
assumed: `pinentry-program` is in `parse_rereadable_options`, so a reload suffices and
the cached PIN and ssh sockets survive; and gpg-agent parses the system config before
the user config, so the user file wins. This replaces the six-step second-agent recipe
in the nix repo (`modules/features/nixos/yubikey.nix:43-55`), which stays as the
fallback for a wedged agent. **The override outlives the shell and the reboot**, so
`ykd` is not optional — curses left in force gives the sops-nix user service no terminal
and fails as `0 successful groups required, got 0`. A self-detecting wrapper was ruled
out: `$DISPLAY` and `$GPG_TTY` reach pinentry over ASSUAN after the exec, not through
its environment.

## 2026-09-29

- Added `.config/nvim/lua/utils/obsidian_template.lua`, a bridge from Neovim to the Notes vault's own template renderer. The vault writes its templates in Templater syntax (`<% %>`) and obsidian.nvim reads `{{key}}` only, so `:Obsidian template` inserted the tags verbatim and seven prompting templates were unusable outside Obsidian. The bridge finds the vault by walking up to `.obsidian`, asks `bin/render_template.py --describe` which prompts a template declares, collects the answers with `vim.fn.input`, and renders with `--var` and `--json`. It reads Templater's own folder map so both apps file a note in the same place, and it prefers the vault `.venv` but falls back to `python3`. `<localleader>ot` and `<localleader>on` now call `:ObsidianTemplate` and `:ObsidianNoteFromTemplate`. Fifteen headless checks pass against a sandbox vault. See [2026-09-29.md](2026-09-29.md).

## 2026-09-17

- Turned `summarize-meeting` into a three-phase Workflow script, `.claude/workflows/summarize-meeting.js`. Phase Read finds the source (a stub note in the vault, a transcript file, or today's schedule) and returns the meeting facts. Phase Minutes writes the Obsidian note and links it in the daily note. Phase Tasks adds every action item to `~/Notes/todo.txt` with `tuxedo add`. `.claude/commands/summarize-meeting.md` became a launcher. The opencode copy gained the same tuxedo step, self-contained. See [2026-09-17.md](2026-09-17.md).

## 2026-09-06

- Compared `release/2026-W37` against `main` (26 commits, 27 files) and documented the branch. Added the `## [3.1.0] - 2026-09-06` section to `CHANGELOG.md`. Updated `README.md`: the `.claude/skills/` and `.claude/workflows/` entries, the `scripts/` entry in the Neovim tree, and a new `### Espanso - Date Snippets` section. See [2026-09-06.md](2026-09-06.md).

## 2026-08-14

- Added an `AWS login` phase to the `debug-ticket` workflow in `.claude/workflows/debug-ticket.js`, between Triage and CloudWatch. It maps the ticket environment to one of the eight profiles in `~/.aws/config`, tests the session with `aws sts get-caller-identity`, and runs `aws sso login --profile <env>` only when needed. A failed login stops the workflow with `status: "aws_login_required"` rather than querying CloudWatch with dead credentials. Added five AWS permissions to `.claude/settings.local.json`. See [2026-08-14.md](2026-08-14.md).

## 2026-08-13

- Added CloudWatch as the second phase of the `debug-ticket` workflow in `.claude/workflows/debug-ticket.js`. The new phase queries `aws logs filter-log-events` using triage facts (component, environment, errors, reported date) and threads findings through all downstream agents (lenses, skeptics, report). The phase is non-blocking: missing AWS credentials are recorded and the workflow continues. See [2026-13-08.md](2026-13-08.md).

## 2026-08-12

- Added a `### Unix Philosophy` subsection to `## Code Development Standards` in `.claude/CLAUDE.md`. Eight rules cover composition, plain text, scriptability, silence, loud failure, prototyping, and simplicity. The file is staged in git. See [2026-08-12.md](2026-08-12.md).
