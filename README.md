![GitHub tag (latest SemVer)](https://img.shields.io/github/v/tag/hsteinshiromoto/dotfiles?style=flat)
![LICENSE](https://img.shields.io/badge/license-MIT-lightgrey.svg)

# Dotfiles

This repository contains the user's configuration files. These files are place to their target location of each application by using symlinks with `gnustow`.

## Structure

The structure of this repository mirrors the `$HOME` directory structure exactly.

### Directory Overview

```shell
.
├── .claude                                 <- # Global Claude Code's settings
│   ├── agents
│   ├── commands
│   ├── hooks
│   ├── skills
│   └── workflows
├── .config                                 <- # $XDG_CONFIG configuration files
│   ├── amnesia
│   ├── atuin
│   ├── bat
│   ├── btop
│   ├── claude
│   ├── code-server
│   ├── espanso
│   │   ├── config
│   │   ├── match
│   │   └── scripts
│   ├── eza
│   ├── ghostty
│   │   └── themes
│   ├── hammerspoon                         <- # Hammerspoon configuration files (MacOS only)
│   ├── hypr                                <- # Hyprland configuration files (Linux only)
│   ├── karabiner                           <- # Karabiner elements configuration files (MacOS only)
│   │   ├── assets
│   │   │   └── complex_modifications
│   │   └── automatic_backups
│   ├── kitty
│   ├── lazygit
│   ├── mc                                  <- # Midnight Commander settings
│   ├── neofetch
│   ├── nvim                                <- # Neovim configuration folder
│   │   ├── lsp                             <- # LSP server configurations
│   │   ├── lua
│   │   │   ├── config                      <- # Core Neovim configurations
│   │   │   ├── core                        <- # Core functionality
│   │   │   ├── plugins                     <- # Plugin configurations
│   │   │   │   ├── ai
│   │   │   │   ├── colorscheme             <- # Theme configurations
│   │   │   │   ├── completion              <- # Completion plugins
│   │   │   │   ├── extras                  <- # Additional functionality
│   │   │   │   │   ├── lang                <- # Language-specific plugins
│   │   │   │   │   ├── pde                 <- # Personal Development Environment
│   │   │   │   │   │   └── notes           <- # Note-taking (Obsidian, etc.)
│   │   │   │   │   └── ui                  <- # UI enhancements
│   │   │   │   │       ├── statuscol       <- # Status column customization
│   │   │   │   │       └── statusline      <- # Statusline configuration
│   │   │   │   ├── local                   <- # Local/custom plugins
│   │   │   │   │   └── todo_picker
│   │   │   │   ├── server                  <- # Server-related plugins
│   │   │   │   └── test                    <- # Testing plugins
│   │   │   └── utils                       <- # Utility functions
│   │   ├── scripts                         <- # Shell scripts called by the config (dashboard panes)
│   │   └── snippets
│   ├── opencode
│   │   ├── agents
│   │   └── commands
│   ├── television
│   │   └── cable
│   ├── tmuxinator
│   └── yazi
│       └── flavors
│           └── tokyo-night.yazi
├── .gnupg                                  <- # Gnupg settings
├── .lima
│   └── default
├── .local
│   ├── bin
│   └── share
│       ├── code-server
│       └── mc
├── .ssh                                    <- # SSH settings
├── .vscode
├── bin
├── journal
├── macos
│   └── Library
│       ├── Application Support
│       │   ├── Code
│       │   └── espanso
│       │       ├── match
│       │       └── user
│       ├── KeyBindings
│       └── Preferences
├── utils
│   └── prompts                             <- # Do not stow this folder
├── .tmux.conf                              <- # Tmux settings file
└── .zshrc                                  <- # Z shell settings file
```

## Workflow

### Stow the dotfiles into `$HOME`

| Command | Effect |
| --- | --- |
| `make stow-check` | Shows every link stow would make. Changes nothing. Run it first. |
| `make stow` | Deletes the `$HOME` symlinks that point into this repo, then links everything again. |
| `make unstow` | Removes the symlinks that stow owns. |

`make stow` deletes the old links on purpose. Links made by hand point at an absolute path, stow refuses to replace them, and the run stops with `existing target is not owned by stow`. The target removes them and lets stow make its own relative links.

What is linked is decided by `.stow-local-ignore`, not by the command. The file ignores the repository infrastructure (`Makefile`, `README.md`, `bin/`, `journal/`, `utils/`, `macos/`) and the configurations that must stay machine-local (`.ssh`, `.gnupg`, `.gitconfig`, `.claude/settings.local.json`, `.config/opencode/opencode.json`, `.lima`). Everything else in the repository is linked.

Two pattern forms are used in that file:

- A pattern without `/` is matched against the file name at any depth. Example: `^.*\.DS_Store$`.
- A pattern with `/` is matched against the path from the repository root, which starts with `/`. Example: `^/README\.md$`.

Use the second form for repository-only entries. A name-only rule such as `^README\.md$` also hides each nested `README.md`.

`.stowrc` holds stow options only. Do not put ignore rules there.

### Add a new dotfile

1. Put the file in the repository, at the same path it has under `$HOME`:

```bash
cp -r ~/.config/myapp .config/myapp
```

2. Remove the original, or `make stow` stops on the conflict:

```bash
mv ~/.config/myapp ~/.config/myapp.bak
```

3. Link it and check the result:

```bash
make stow
readlink ~/.config/myapp   # ../dotfiles/.config/myapp
```

4. Delete the backup, then commit the new files.

### Stop stowing a file

Add a rule to `.stow-local-ignore`, then run `make stow`. The `--restow` flag removes the link that is now ignored.

## Application-Specific Configuration

### Espanso - System-Wide Configuration

Espanso supports custom config directories via the `ESPANSO_CONFIG_DIR` environment variable. However, since Espanso runs as a macOS LaunchAgent (not from your shell), setting this variable in shell configs like `.zshrc` won't work for system-wide text expansion.

#### Making Config Work System-Wide

To use `~/.config/espanso` instead of the default `~/Library/Application Support/espanso`:

1. **Modify the LaunchAgent plist** at `~/Library/LaunchAgents/com.federicoterzi.espanso.plist`:

```xml
<key>EnvironmentVariables</key>
<dict>
    <key>PATH</key>
    <string>/usr/bin:/bin:/usr/sbin:/sbin</string>
    <key>ESPANSO_CONFIG_DIR</key>
    <string>/Users/YOUR_USERNAME/.config/espanso</string>
</dict>
```

2. **Reload Espanso**:

```bash
launchctl unload ~/Library/LaunchAgents/com.federicoterzi.espanso.plist
launchctl load ~/Library/LaunchAgents/com.federicoterzi.espanso.plist
# or simply
espanso restart
```

**Note**: The LaunchAgent plist file is managed by Espanso itself and should not be added to this dotfiles repo. Only the config files in `.config/espanso/` are managed by stow.

### Espanso - Base Snippets

The file `.config/espanso/match/base.yml` holds general snippets. The date triggers start
with `;`, the same style as `git.yml`. The `:uuid7:` and `:dname:` triggers need a word
boundary.

| Trigger | Result |
| --- | --- |
| `;ttd` | Today, as `YYYY-MM-DD` |
| `;tyd` | Yesterday, as `YYYY-MM-DD` |
| `;ttm` | Tomorrow, as `YYYY-MM-DD` |
| `:uuid7:` | A new UUID version 7 |
| `:dname:` | A random Docker-style name, such as `eager_turing` |

`;tyd` and `;ttm` call `date -v`, which is BSD only. These two triggers work on macOS. They
fail on Linux. The other three use `python3`.

### Espanso - Git Snippets

The file `.config/espanso/match/git.yml` holds git command prefixes. Each trigger starts
with `;`.

| Trigger | Result |
| --- | --- |
| `;ga` | `git add ` |
| `;gc` | `git commit -m ""` |
| `;gp` | `git push` |
| `;gt` | `git tag -a -m ""` |
| `;gff` | `git flow feature start ` |
| `;gfr` | `git flow release start ` |
| `;gfh` | `git flow hotfix start ` |
| `;gfb` | `git flow bugfix start ` |
| `;bf` | `[bugfix]` |

### Espanso - Typo Correction

The file `.config/espanso/match/typo.yml` corrects common English typos on a word boundary.
For example, `teh` becomes `the`. Read the file for the full list.

### Espanso - Date Snippets

The file `.config/espanso/match/dates.yml` holds offset-date matches. Type an offset such as
`-18d`, `+2w`, `-3m`, or `+5y`. Espanso replaces it with the date, in the format of one target:
Obsidian, bash, PowerShell, Python, or JavaScript.

#### Obsidian Note Links

The file `.config/espanso/match/obsidian.yml` holds matches that write a wikilink to a
periodic note. Each trigger starts with `;`, the same style as `git.yml`. Every match has a
short code, and most also have a longer alias.

| Trigger | Alias | Result on Sunday 2026-10-04 |
| --- | --- | --- |
| `;otd` | `;today` | `[[2026-10-04\|today]]` |
| `;oyd` | `;yesterday` | `[[2026-10-03\|yesterday]]` |
| `;otm` | `;tomorrow` | `[[2026-10-05\|tomorrow]]` |
| `;omon` … `;osun` | `;nextmon` … `;nextsun` | `;omon` gives `[[2026-10-05\|next monday]]` |
| `;olmon` … `;olsun` | `;lastmon` … `;lastsun` | `;olfri` gives `[[2026-10-02\|last friday]]` |
| `;owk` | `;week` | `[[2026-W40\|this week]]` |
| `;onwk` | `;nextweek` | `[[2026-W41\|next week]]` |
| `;olwk` | `;lastweek` | `[[2026-W39\|last week]]` |
| `;omth` | none | `[[2026-10\|this month]]` |
| `;oqtr` | `;quarter` | `[[2026-Q4\|this quarter]]` |
| `;oyr` | `;year` | `[[2026\|this year]]` |

The note names match both vaults and `~/.config/nvim/lua/plugins/obsidian.lua`: daily
`YYYY-MM-DD`, weekly `YYYY-Www` on the ISO week-year, monthly `YYYY-MM`, quarterly
`YYYY-Qn`, and yearly `YYYY`.

Three rules explain the shape of this table.

1. The old triggers `[[today]]` and `[[next monday]]` are gone. Obsidian adds `]]` for you
   when you type `[[`, and it opens the link suggester. You cannot type a bracketed trigger
   cleanly, and espanso then writes into an open popup. The replacement supplies its own
   brackets, so the old triggers cannot return as aliases.
2. No trigger is a prefix of another trigger. Espanso expands the shorter one as soon as it
   matches, which leaves the longer one dead. This is why `;omonth` does not exist: `;omon`
   comes first. Use `;omth`.
3. `;mon` through `;sun` never return today. BSD `date -v+mon` returns today when today is
   a Monday, so the old `[[next monday]]` linked to the note you were already in.

Do not add `word: true` to this file. Espanso fires a `right_word` trigger only after you
type a separator behind it, so `;otd` would wait for a space.

#### Obsidian Task Fields

The file `.config/espanso/match/obsidian_tasks.yml` holds matches that write a field for the
Obsidian Tasks plugin. The fields use the Dataview format of the plugin. Each trigger starts
with `;`, the same style as `obsidian.yml`.

| Trigger | Result on Sunday 2026-10-04 |
| --- | --- |
| `;opx` `;oph` `;opm` `;opl` `;opz` | `[priority:: highest]` down to `[priority:: lowest]` |
| `;odue` | `[due:: 2026-10-04]` |
| `;odtm` | `[due:: 2026-10-05]` |
| `;odmon` … `;odsun` | `;odmon` gives `[due:: 2026-10-05]` |
| `;osch` | `[scheduled:: 2026-10-04]` |
| `;osctm` | `[scheduled:: 2026-10-05]` |
| `;ostart` | `[start:: 2026-10-04]` |
| `;osttm` | `[start:: 2026-10-05]` |
| `;ocre` | `[created:: 2026-10-04]` |
| `;odone` | `[completion:: 2026-10-04]` |
| `;ocan` | `[cancelled:: 2026-10-04]` |
| `;otask` | `- [ ] ` |

Set Task Format to `Dataview` in the settings of the Tasks plugin. The default format is
`Tasks Emoji Format`, which shows these fields as plain text.

Three rules explain the shape of this table.

1. The fields use one pair of brackets, not two. `[due:: 2026-10-04]` is an inline field.
   `[[due:: 2026-10-04]]` is a wikilink to a note of that name, and no plugin reads it as a
   field.
2. No trigger is a prefix of another trigger, for the reason given above. This is why the
   highest and lowest priorities are `;opx` and `;opz`. A `;ophh` would be dead behind
   `;oph`. For the same reason, scheduled tomorrow is `;osctm` and not `;oschtm`.
3. The plugin names the done date `completion`. The other field names also come from the
   Dataview Format page of the plugin reference.

The `due` field has a trigger for every weekday. The `scheduled` and `start` fields stop at
tomorrow. Add the weekdays in the same pattern if you need them.

#### Date Resolution Helper

The script `.config/espanso/scripts/obsidian_date.py` does all of the date arithmetic.
Both `obsidian.yml` and `obsidian_tasks.yml` call it with one spec. The matches in
`obsidian.yml` wrap the single line of output in a wikilink. The matches in
`obsidian_tasks.yml` wrap it in an inline field.

```bash
python3 .config/espanso/scripts/obsidian_date.py today      # 2026-10-04
python3 .config/espanso/scripts/obsidian_date.py next:mon   # 2026-10-05
python3 .config/espanso/scripts/obsidian_date.py week-1     # 2026-W39
```

The script uses the standard library only, and it stays compatible with Python 3.9. The
espanso LaunchAgent runs with `PATH` set to `/usr/bin:/bin:/usr/sbin:/sbin`. The interpreter
is therefore `/usr/bin/python3`, and `uv` cannot be reached. An inline `date` call is not an
option either. The flag `date -v` works only on BSD, and `date -d` works only on GNU, and
this repository stows to both.

Run `make espanso-test` to check the script. The tests are doctests inside the docstrings.

## Atuin

`.config/atuin/config.toml` is stowed to `~/.config/atuin`. The atuin binary itself comes from Nix, not from here: `programs.atuin` in `~/.config/nix/modules/features/home/shell.nix` pins it to `pkgs.unstable.atuin`.

The daemon is on (`[daemon] enabled` and `autostart`), and `[threads] capture` records the sessions of coding agents such as Claude Code into the encrypted record store and syncs them. `atuin resume` searches, resumes and forks those sessions across machines. Capture happens in the daemon, so `[threads]` does nothing without `[daemon] enabled`.

Two settings in the config are version-sensitive: `threads.capture` is named `capture` on atuin 18.24.x and `enabled` from 18.25.1, and `[tmux]`/`[ai]` need a build newer than the 18.15.2 the commented sample in the file was written against.

The Claude Code side of the link — the MCP server and the three `atuin hook claude-code` entries in `~/.claude/settings.json` — is declared in `~/.config/nix/modules/features/home/claude.nix`, not here. Do not run `atuin hook install claude-code`: it writes the same entries into a file Home Manager overwrites on every rebuild.

### Atuin to sesh

`.config/television/cable/atuin.toml` turns shell history into tmux sessions. Press `prefix + a`, search any command you have run, and Enter runs `sesh connect` on the directory that command ran in. The search matches the command and the path, so either one finds the session.

The source command is `atuin search --filter-mode global --format '{directory}\t{command}' --print0` piped through `tr`, which turns the newlines inside a multiline command into spaces and the NUL into the row separator. Television does not template a source command, so the braces reach atuin unexpanded; `display`, `preview` and the actions use `{split:\t:N}`.

This channel does not feed directories into sesh as a list source, and `[frecency]` in `sesh.toml` is not used either. Without atuin sync, atuin only records directories this machine has already visited, and zoxide holds all of them plus 61 more.

### Atuin threads

`.config/television/cable/atuin-threads.toml` lists the coding-agent sessions `[threads]` captured. Press `prefix + C`, search any session by its title, its harness or the directory it ran in, and Enter runs `atuin threads resume`, which is `cd <cwd> && claude --resume <session id>`. The preview pane shows the session's messages through `atuin threads show`.

The source is `atuin threads list --style ndjson` piped through `jq -r '… | @tsv'`. `@tsv` escapes a tab or a newline inside a title, so one session stays one row. The selected row carries the 32-character atuin id, which `show` and `resume` both accept.

The binding opens a window, not a popup like `prefix + a`. A popup closes when its command exits, which would take the resumed session down with it.

## Ghostty

The colour scheme is Blade Runner, from [`alibi85/blade-runner.nvim`](https://github.com/alibi85/blade-runner.nvim). Ghostty is the only thing using it. Neovim and tmux are both on TokyoNight Night, so in practice Blade Runner shows only where nothing else paints over it, which is the window margins and the parts of the screen tmux leaves alone.

`.config/ghostty/themes/blade-runner` holds the palette. `.config/ghostty/shaders/` holds the two bloom shaders. All three files are copied from the theme repository, which generates them, so change the palette upstream rather than editing these copies. The plugin itself is no longer installed in Neovim, so those copies are the only local trace of it.

**The two shaders now diverge from upstream, in two ways.** They carry a seventeenth source colour, `C_PURPLE` at index 4, which the generator does not produce. It was added so the prompt's folder segment could be purple and still glow: upstream ships no purple, and no purple can glow without one, because the shader routes every blue-dominant colour to the single `#55A2FF` ray. And `C_BLUE` is raised from upstream's gain 0.35 and sigma 5.64 to 1.21 and 9.18. Upstream keeps blue faint because it colours operators and brackets, which are everywhere in code, but at that strength it does not read as glowing at all. That is safe only while nothing else on screen sits on the blue ray; Neovim and tmux are on TokyoNight and none of their blues match. Regenerating the shaders from the theme repository drops both changes, and the folder and the clock stop glowing.

That is recoverable rather than something to remember. After refreshing the shaders from upstream, run `make ghostty-shaders`, which re-applies both changes and then prints the resulting source colours. `make ghostty-shaders-check` answers whether they are currently applied and exits non-zero when they are not, so it works in a pre-commit hook or CI.

`apply-local-changes.mjs` is idempotent, so running it on already-patched files is a no-op and there is no way to apply the ray twice. It reads the background constants out of the shader rather than carrying its own copy, so an upstream palette change cannot silently produce wrong ray vectors, and it parses the arrays structurally rather than by line number or patch context, so an upstream edit elsewhere in the file does not break it. What it deliberately cannot survive is upstream renaming an array, shifting the hue-sector constants, or adding a source colour of its own: each of those fails an assertion rather than producing a quietly wrong shader. If that happens, read the script's header, which explains what the two changes are and why.

`glowcheck.mjs` beside the shaders answers "will this colour glow", which is not a question you can settle by eye, because the ray spans every brightness along its length and darkening a colour does not take it off one. Run `node glowcheck.mjs '#RRGGBB'`, or with no arguments to list the source colours and their gains. It parses the rays out of `blade-runner-bloom-h.glsl` rather than keeping its own copy, so adding a ray cannot leave it stale, and it refuses to report anything if its controls fail. The hue-sector dispatch is the one thing it duplicates; change those constants in the shader and change `SECTORS` to match.

Adding a source colour means editing, in both `.glsl` files, every array indexed by token: `TOK_HALO`, `TOK_PARM`, `TOK_HGAIN`, `DS0`, `DL0`, `DS1`, `DL1`, `DLIN0` and `DLIN1`. It also means shifting the hue-sector constants in `classifyPixel`, since inserting at index 4 moves every later token up by one. `MOAT_16` is not one of these: it is a 4 by 4 grid of sample offsets whose size of 16 is a coincidence, and resizing it would corrupt the moat pass.

Two things make this verifiable. The ray vectors are derived, not free: `DS0[k]` is `SRC[k] - BG0` paired with `1/|d|^2`, `DL0` is the same in gamma-2.0 space, and `DLIN0` is the same in linear space against `BG0_LIN`, so a new row can be computed and checked against an existing one before it is trusted. And the shaders compile: `nix run nixpkgs#glslang -- -S frag --target-env opengl <wrapped file>` catches an array whose declared size does not match its contents. It does not catch a wrong hue-sector constant, because that is a runtime index, so check those by reading them.

The bloom shader gives neon accents a halo. It reads the pixels on screen and only paints a glow where it finds the Blade Runner background `#141A28`. That is how it leaves other Ghostty themes alone, and it is also why four separate things can stop it:

- `window-colorspace = display-p3`. Ghostty's default `srgb` shifts `#141A28`, so the shader no longer recognises it.
- `background-opacity = 1`. A transparent background breaks the same colour test.
- Truecolor passthrough in tmux, which `.tmux.conf` sets with `terminal-features ",*:RGB"` and the matching `xterm-ghostty` override. Ghostty starts tmux on launch, so without this the exact hex values never arrive.
- No tmux pane background on the active pane. `window-style` and `window-active-style` in `.tmux.conf` paint every pane, which replaces `#141A28` before the shader sees it. `window-active-style` is now `fg=terminal,bg=terminal`, which inherits Ghostty's background, so the active pane glows. It must be `terminal` and not `default`, because in a tmux style `default` means inherit `window-style`, which would dim the active pane along with the rest and leave the shader nothing to find. `window-style` stays at a flat `#141622`, so inactive panes are still dim and still do not glow. That is the intended trade: the dim effect marks which pane has focus.

On a non-Retina display, set `BLOOM_SCALE` to `0.5` at the top of both `.glsl` files. To go back to the flat palette, comment out the `custom-shader` lines in `.config/ghostty/config`. The colours stay the same and only the glow goes.

## Tmux

Tmux plugins are installed and maintained using TPM. Refer to `.tmux.conf`.

The status bar, inactive panes and copy mode use TokyoNight, hand-copied from `folke/tokyonight.nvim`'s tmux extra rather than sourced from it. The active pane is the exception: `window-active-style` is `fg=terminal,bg=terminal` so that it inherits Ghostty's background and the Blade Runner bloom shader can key off it. See the Ghostty section above for why. The colours live inline in `status-left`, `status-right` and the `window-status-*` formats, where an inline `#[fg=...]` beats `status-style` and `window-status-current-style`, so a theme file cannot recolour the bar on its own.

The format strings contain powerline separator glyphs (U+E0B0 to U+E0B3), which do not show up in most tool output. Edit the hex values in place and never retype those lines, or the separators are lost.

## ZSH

Zsh plugins are installed using `zgenom`. Refer to `.zshrc`

`.zshrc` recolours `zsh-syntax-highlighting` near the end of the file, before the zoxide initialiser. This is not a style preference. The plugin's defaults are ANSI colour names, and in the Blade Runner palette `green`, `yellow`, `cyan` and `magenta` all resolve to colours the bloom shader glows, while `bold` promotes `red` to another one. Left alone, everything typed at the prompt blooms. The replacements were each measured against the shader's classifier.

Two traps if you edit that block. A dim colour is not a safe colour: the shader matches a ray from the background outward, and that ray covers every brightness along its length, so darkening a red keeps it on the red ray. And the block must stay outside the `if ! zgenom saved` branch, which runs only when the init script is regenerated.

## Starship

`.config/starship.toml` is a symlink to the active theme, not a file of its own. `STARSHIP_CONFIG` is exported by the nix-managed zsh init and points at that same path, so the link is what selects the theme and switching means re-pointing it:

    ln -sfn starship_blade_runner.toml ~/dotfiles/.config/starship.toml

The variants beside it are `starship_blade_runner.toml`, `starship_tokyo_night.toml` and `starship_gruvbox.toml`. Blade Runner is active, matching Ghostty.

TokyoNight and Gruvbox share one layout and differ only in hex values. Their format strings hold nerd-font icons and powerline separators that do not survive being retyped, so build a new variant of those two by running a hex substitution over a copy.

Blade Runner is a separate layout and the rules for it are different, because it is written to glow under the bloom shader:

- No background colour anywhere. The shader measures each glyph against the terminal background `#141A28`, so text on a segment background is measured against the wrong base and does not glow. That rules out powerline segments.
- Every foreground is an exact hex from the shader's own list, which the file's header comment carries. A colour off that list renders fine and glows not at all.
- Never a named colour. Ghostty sets `bold-is-bright`, which maps a named colour to a palette entry outside the list.
- Pure ASCII, which is also why it has no icons and no prompt arrow.

Because it holds no glyphs, this one variant can be edited and retyped freely.

## Favorite Commands

### Find

Find a file in the current directory
```bash
find . -type f -name "<filename>"
```

Run grep on every file returned by find
```bash
find . -type f -name "<filename>" -exec grep -n "<string>" -i /dev/null —color=always {} ';'
```

### Delta

Compare two files using delta and show the output side-by-side with line numbers
```bash
delta <file1> <file2> -sn

```


## Troubleshoot

### Atuin

If the you get the following issue with `atuin`, when trying to setup symlink to the config file:
```bash
$ ln -sf /Users/hsteinshiromoto/Projects/dotfiles.linux/.config/atuin /Users/hsteinshiromoto/.config

ln: /Users/hsteinshiromoto/.config/atuin: Operation not permitted
```

Use the following solution: Clean destination and check permissions
1. Check what exists at destination
```bash
ls -la ~/.config/atuin
```

2. Remove existing file/directory (backup first if needed)
```bash
rm -rf ~/.config/atuin
```

3. Ensure parent directory has correct permissions
```bash
chmod 755 ~/.config
```

4. Retry with absolute paths
```bash
ln -sf "$HOME/dotfile/.config/atuin" "$HOME/.config/atuin"
```

### References

[1] https://systemcrafters.net/managing-your-dotfiles/using-gnu-stow/
[2] https://www.youtube.com/watch?v=Z8BL8mdzWHI
