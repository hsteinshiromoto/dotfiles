# ---
# The following command is to avoid freeze the terminal [1]
#
# References:
# 	[1] https://unix.stackexchange.com/questions/12107/how-to-unfreeze-after-accidentally-pressing-ctrl-s-in-a-terminal
# ---
stty ixany
stty ixoff -ixon

# Source home-manager session variables
if [ -f "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ]; then
  . "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
#ZSH_THEME="powerlevel10k/powerlevel10k"
ZSH_THEME="tokyonight"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
HIST_STAMPS="yyyy-mm-dd"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# ---
# Plugins
# ---
# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
# plugins=(git docker tmux)
#
# The plugins are installes using zgenom plugin manager.
# To install most of these plugins add zgenom load githubuser/reponame to .zshrc
# ---
# Configuration: zsh-autosuggestions
#
# Must be set before zgenom sources the plugin below, because
# zsh-autosuggestions reads these at load time.
#
# `atuin init zsh` prepends an "atuin" strategy that forks the atuin binary to
# query a ~10 MB SQLite database (10-20 ms warm, ~80 ms cold). The plugin
# already runs that fetch asynchronously - it sets USE_ASYNC itself on zsh
# >= 5.0.8 - so BUFFER_MAX_SIZE is what actually helps: it stops the query
# firing at all past 60 characters, where a suggestion is useless anyway.
# USE_ASYNC is set here only to pin the behaviour rather than inherit it from
# a version check.
#
# MANUAL_REBIND skips the widget re-binding the plugin otherwise repeats on
# every prompt. It is safe here only because no plugin loaded after
# zsh-autosuggestions defines new ZLE widgets; revisit it if that changes.
#
# References:
# 	[1] https://github.com/zsh-users/zsh-autosuggestions#disabling-automatic-widget-re-binding
# 	[2] ~/.zgenom/sources/zsh-users/zsh-autosuggestions/___/zsh-autosuggestions.zsh:862
# ---
ZSH_AUTOSUGGEST_USE_ASYNC=1
ZSH_AUTOSUGGEST_MANUAL_REBIND=1
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=60

source "${HOME}/.zgenom/zgenom.zsh"

# Check for plugin and zgenom updates every 7 days
# This does not increase the startup time.
zgenom autoupdate

# if the init script doesn't exist
if ! zgenom saved; then
    echo "Creating a zgenom save"

		zgenom load zsh-users/zsh-autosuggestions
		zgenom load zsh-users/zsh-syntax-highlighting

		zgenom save

EOPLUGINS
    # ^ can't indent this EOPLUGINS

    # add binaries
    zgenom bin tj/git-extras

    # completions
    zgenom load zsh-users/zsh-completions
		zgenom load softmoth/zsh-vim-mode

		# save all to init script
    zgenom save

    # Compile your zsh files
    zgenom compile "$HOME/.zshrc"
fi

# source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
if [[ -n $SSH_CONNECTION ]]; then
   export EDITOR='nvim'
else
   export EDITOR='nvim'
fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

# ---
# Detects the OS
#
# References:
# 	[1] https://stackoverflow.com/questions/3466166/how-to-check-if-running-in-cygwin-mac-or-linux
# ---

unameOut="$(uname -s)"
case "${unameOut}" in
    Linux*)     machine=Linux;;
    Darwin*)    machine=Mac;;
    CYGWIN*)    machine=Cygwin;;
    MINGW*)     machine=MinGw;;
    MSYS_NT*)   machine=Git;;
    *)          machine="UNKNOWN:${unameOut}"
esac

# ---
# Path
# ---
if [[ ${unameOut} == "Linux" ]]; then
	export PATH="$PATH:/opt/nvim-linux64/bin:/nix/var/nix/profiles/default/bin:$HOME/.local/bin"
elif [[ ${unameOut} == "Darwin" ]]; then
	export PATH=/usr/local/MacGPG2/bin:/opt/homebrew/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/Applications/VMware:/Users/hsteinshiromoto/.local/bin:$HOME/.local/state/nix/profiles/profile/bin:/run/current-system/sw/bin:$HOME/.cargo/bin
fi

export PATH="$PATH:/nix/var/nix/profiles/default/bin:$HOME/.tmux/plugins/tpm"

# ---
# SSH
# ---

# Use GPG Agent for Authentification
#
# References:
# 	[1] https://gist.github.com/mcattarinussi/834fc4b641ff4572018d0c665e5a94d3
unset SSH_AGENT_PID
# Do NOT clobber an agent forwarded in over SSH. Without this guard sshd's
# forwarded SSH_AUTH_SOCK is replaced by the LOCAL gpg-agent, which on a host
# with no YubiKey inserted has no identities at all -- and pam_rssh on servidor
# then fails sudo with "None of these keys passed authentication", with no
# password prompt and nothing useful in `journalctl -t sudo`.
#
# A bare [ -z "$SSH_AUTH_SOCK" ] guard would be wrong on macOS, where launchd
# presets the variable to Apple's own agent, which holds no keys either. Keying
# on SSH_CONNECTION is correct in all four cases: local shell and console fall
# through to gpg-agent, `ssh -A` keeps the forwarded agent, and `ssh` without
# -A still gets the local gpg-agent.
if [ -z "$SSH_CONNECTION" ] || [ -z "$SSH_AUTH_SOCK" ]; then
  export SSH_AUTH_SOCK="$(gpgconf --list-dirs agent-ssh-socket)"
fi
export GPG_TTY=$(tty)
gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1

# ---
# Terminal Info Configuration
#
# Set TERMINFO_DIRS to ensure tmux can find terminal definitions
# Includes user terminfo, Ghostty app bundle, and system terminfo
# ---
export TERMINFO_DIRS=$HOME/.terminfo:/Applications/Ghostty.app/Contents/Resources/terminfo:/usr/share/terminfo

#
# ---
# Configuration: tmux
#
# References:
# 	[1] https://github.com/ohmyzsh/ohmyzsh/blob/fff073b55defed72a0a1aac4e853b165f208735b/plugins/tmux/tmux.plugin.zsh#L8
# ---
if [[ ${unameOut} == "Linux" ]]; then
	# Automatically start tmux when zsh is started [1]
	ZSH_TMUX_AUTOSTART=false
	#
	# Keep a tmux server available on servidor over SSH, but do not auto-attach.
	if [[ "$(hostname -s)" == "servidor" ]] && [[ -n "$SSH_CONNECTION" ]]; then
		TMUX= tmux start-server >/dev/null 2>&1
	fi
fi
# ---
# Configuration: bat
#
# Bat requires a particular install of the Tokyo Night theme [2].
#
# References:
# 	[1] https://github.com/sharkdp/bat?tab=readme-ov-file#customization
# 	[2] https://github.com/0xTadash1/bat-into-tokyonight
# ---
export BAT_THEME="tokyonight_night"

# ---
# hledger settings
# ---
export LEDGER_FILE=~/hledger/data/main.journal

# ---
# Tab complete
# ---
autoload -U compinit
zstyle ':completion:*' menu select
zmodload zsh/complist
compinit
_comp_options+=(globdots)							# Include hidden files

# ---
# Vi mode
# ---
bindkey -v
export KEYTIMEOUT=1

# Cursor shape tracks the keymap, mirroring Neovim's default 'guicursor':
# block in normal and visual, beam in insert, underline in replace.
# DECSCUSR codes: 2 = steady block, 4 = steady underline, 6 = steady beam.
function _cursor_shape() {
	printf '\e[%s q' "$1"
}

# Starship wraps a pre-existing zle-keymap-select instead of replacing it, so
# this must be defined before `starship init zsh` runs further down.
function zle-keymap-select() {
	case $KEYMAP in
		vicmd|visual|viopp) _cursor_shape 2 ;;
		*) [[ $ZLE_STATE == *overwrite* ]] && _cursor_shape 4 || _cursor_shape 6 ;;
	esac
}
zle -N zle-keymap-select

# Every new prompt starts in insert mode.
function zle-line-init() {
	_cursor_shape 6
}
zle -N zle-line-init

# Commands such as nvim and less leave their own cursor behind, so hand them a
# block rather than whatever the last keymap set.
function _cursor_shape_for_command() {
	_cursor_shape 2
}
autoload -Uz add-zsh-hook
add-zsh-hook preexec _cursor_shape_for_command

# ---
# Custom Functions
# ---

# FZF History
#
# References:
# 	[1] https://armno.medium.com/til-using-fzf-to-search-in-command-history-bf6c3ecc465e
hf() {
  print -z $( ([ -n "$ZSH_NAME" ] && fc -l 1 || history) | fzf +s --tac --height "50%" | sed -E 's/ *[0-9]*\*? *//' | sed -E 's/\\/\\\\/g')
}

# FZF git diff
#
# References:
# 	[1] https://medium.com/@GroundControl/better-git-diffs-with-fzf-89083739a9cb
gd() {
  preview="git diff $@ --color=always -- {-1}"
  git diff $@ --name-only | fzf -m --ansi --preview $preview
}

# Yazi
#
# References:
# 	[1] https://yazi-rs.github.io/docs/quick-start
function yz() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

# Pass wrapper to auto-relearn YubiKey
#
# Ensures GPG recognizes the current YubiKey before accessing password store
pass() {
	gpg-connect-agent "scd serialno" "learn --force" /bye >/dev/null 2>&1
	command pass "$@"
}
# ---
# Configuration: aliases
# ---
# References for fzf with bat preview ([1] is the one adopted here):
# 	[1] https://medium.com/@GroundControl/better-git-diffs-with-fzf-89083739a9cb
# 	[2] https://sidneyliebrand.medium.com/how-fzf-and-ripgrep-improved-my-workflow-61c7ca212861
alias rf="fzf --preview 'bat {-1} --color=always'"
alias cd="z"
alias ls="eza --hyperlink -alh --icons=auto --git"
alias ld="lazydocker"
alias lg="lazygit"
alias cat="bat"

alias je="jira issue list -tEpic -s\"To Do\" -s\"InProgress\" --created -90d --order-by rank --reverse"
alias js="jira issue list -tStory -s\"To Do\" -s\"InProgress\" --created -90d --order-by rank --reverse"

# Docker aliases
alias dpl='docker pull'
alias dph='docker push'
dk() {
  docker kill $(docker ps -a | fzf -m --header-lines=1 --preview 'docker inspect {1}' | awk '{print $1}')
}
drm() {
  docker rm $(docker ps -a | fzf -m --header-lines=1 --preview 'docker inspect {1}' | awk '{print $1}')
}
ds() {
  docker stop $(docker ps -a | fzf -m --header-lines=1 --preview 'docker inspect {1}' | awk '{print $1}')
}
drmi() {
  docker rmi $(docker images | fzf -m --header-lines=1 --preview 'docker image inspect {3}' | awk '{print $3}')
}

# Shell aliases

## GPG symmetric encryption. Usage: $ ge path/to/file.ext
alias ge='gpg --encrypt --default-recipient-self'

# Add alias to reload gpg agent with a different yubikey. Usage: $ ykr
alias ykr="gpg-connect-agent 'scd serialno' 'learn --force' /bye"
# ---
# Configuration: gpg-agent pinentry
#
# Which pinentry gpg-agent calls, switchable at runtime.
#
# The nix config pins pinentry-qt on thinkpadt14 (see
# modules/hosts/thinkpadt14/hyprland/core.nix) by writing
# /etc/gnupg/gpg-agent.conf, which is a read-only store symlink. gpg-agent
# parses that file first and ~/.gnupg/gpg-agent.conf second, so a line written
# here wins. pinentry-program sits in the agent's rereadable option set, so a
# reload is enough -- the agent keeps its cached PIN and its ssh sockets.
#
# RUN ykd BEFORE A SWITCH OR A LOGOUT. This override outlives the shell and the
# reboot. curses left in force gives the sops-nix user service no terminal to
# prompt on, and that failure arrives as "0 successful groups required, got 0",
# which reads like a missing key and is not.
#
# qt on a VT still does not draw, because it has no display there. The flavour
# is yours to choose. A prompt with no destination is not fixable by choosing
# one.
# ---
_pinentry_set() {
	local conf="${GNUPGHOME:-$HOME/.gnupg}/gpg-agent.conf"
	local tmp line=""
	if [[ -n $1 ]]; then
		local bin
		bin=$(command -v "pinentry-$1") || { echo "_pinentry_set: pinentry-$1 not on PATH" >&2; return 1; }
		line="pinentry-program $bin"
	fi
	tmp=$(mktemp) || return 1
	grep -v '^pinentry-program' "$conf" 2>/dev/null > "$tmp"
	[[ -n $line ]] && echo "$line" >> "$tmp"
	mv "$tmp" "$conf" && gpgconf --reload gpg-agent
}

## Send the PIN prompt to the terminal. Usage: $ ykt
alias ykt='_pinentry_set curses'

## Send the PIN prompt to the GUI. Usage: $ ykg
alias ykg='_pinentry_set qt'

## Drop the override, back to what nix declares. Usage: $ ykd
alias ykd='_pinentry_set'

## Show which pinentry is in force. Usage: $ ykp
ykp() {
	local conf="${GNUPGHOME:-$HOME/.gnupg}/gpg-agent.conf"
	grep -s ^pinentry-program "$conf" || grep -s ^pinentry-program /etc/gnupg/gpg-agent.conf
}

## List files disk usage within a folder, sort in descending order, show top 20 results. Usage: $ lsz
alias lsz='du -h -d 2 . | sort -rh | head -20'

## Delete file using shred. Usage: $ sd path/to/file.ext
alias sd='shred -u -z -n 3'

alias nix_template='nix flake init -t github:hsteinshiromoto/nix.template'
# ---
# Configuration: Pyenv
# ---
export PYENV_ROOT="$HOME/.pyenv"
command -v pyenv >/dev/null || export PATH="$PYENV_ROOT/bin:$PATH"
# eval "$(pyenv init -)"

# ---
# Configuration: zoxide
#
# Currently raising bugs
# Fix using the comment from G. Frx
# https://stackoverflow.com/questions/36668910/how-do-i-reload-zsh-config-files-without-replacing-the-current-shell
# ---
# eval "$(zoxide init --cmd cd zsh)"
#

# ---
# Configuratino: NeoVIm
# ---
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

export EDITOR=nvim
export VISUAL=nvim

# ---
# Secrets
#
# Dependencies:
# 	[D1] pass: https://www.passwordstore.org/, https://search.nixos.org/packages?channel=24.11&show=pass&from=0&size=50&sort=relevance&type=packages&query=pass
#
# References:
# 	[1] https://medium.com/@hitechluddite/ditch-cleartext-secrets-how-to-safeguard-api-keys-in-zsh-and-bash-with-pass-77f694b9ff64
# ---
# export GEMINI_API_KEY=$(pass show Google/Tokens/GEMINI_API_KEY)
# export ANTHROPIC_API_KEY=$(pass show APIs/ANTHROPIC_API_KEY)
# export JIRA_API_TOKEN=$(pass show APIs/JIRA_API_TOKEN)

# ---
# FZF history
# ---
source <(fzf --zsh)

HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt appendhistory

eval "$(starship init zsh)"
eval "$(tv init zsh)"
eval "$(atuin init zsh)"
# ---
# Keep atuin out of the autosuggestion path.
#
# `atuin init zsh` prepends an "atuin" strategy to ZSH_AUTOSUGGEST_STRATEGY.
# That strategy forks the atuin binary to query a ~10 MB SQLite database:
# measured 20.97 ms per call against 2.83 ms for the built-in history
# strategy. zsh-autosuggestions runs the fetch asynchronously, but the async
# path still costs a `kill -TERM`, a fork of this fully-loaded shell, and a
# blocking read of the child pid on every keystroke, so the query is only
# partly off the critical path.
#
# Ctrl-R still opens atuin's full search; only the inline grey suggestion
# falls back to zsh history.
# ---
ZSH_AUTOSUGGEST_STRATEGY=(history)

# ---
# Colour for Claude Code's shell
#
# Claude Code runs every command with stdout on a pipe, so each tool's
# isatty() check fails and each one turns its own colour off. Measured on
# 2026-12-14: TERM arrives intact as tmux-256color and NO_COLOR is unset, so
# neither of those is the cause, and ANSI that does reach the transcript is
# painted rather than printed literally. The colour is not blocked. It is
# simply never asked for.
#
# These aliases ask for it. CLAUDECODE=1 is set by Claude Code and by nothing
# else, so an interactive shell, a script and a cron job all keep the
# behaviour they have today.
#
# grep, rg, jq and cat are deliberately absent. Their output is parsed at
# least as often as it is read, and a colour escape wrapping a line number
# breaks the next `cut -d:` or `$(...)` that consumes it. Claude passes
# --color=always to those by hand when the output is for a person to read.
#
# One known cost: `git diff > file.patch` now writes escapes into the patch.
# Use `\git` or `command git` to bypass the alias when the output must be
# machine-readable. Git's plumbing is unaffected either way -- rev-parse,
# branch --show-current and status --porcelain stay plain under color.ui.
# ---
if [[ -n ${CLAUDECODE-} ]]; then
  alias git='git -c color.ui=always'
  alias ls='eza --hyperlink -alh --icons=auto --git --color=always'
  alias diff='diff --color=always'
  alias tree='tree -C'
fi

# ---
# Keep the command line out of the Blade Runner bloom shader.
#
# The shader glows a glyph only when its colour sits on the ray from the
# terminal background #141A28 toward one of sixteen source colours. The
# defaults in zsh-syntax-highlighting are ANSI names, and in this palette
# green, yellow, cyan, magenta and bold red all resolve to source colours, so
# nearly everything typed bloomed. These replacements were each checked
# against the shader's own classifier and none of them matches a ray.
#
# Before changing one, check the new value. Anything saturated in the teal,
# yellow, coral or pink families is likely to land back on a ray. Muted and
# blue-leaning colours do not.
#
# This block must stay outside the `if ! zgenom saved` branch above, which
# runs only when the init script is regenerated.
# ---
typeset -gA ZSH_HIGHLIGHT_STYLES

# was green: commands, builtins, functions, aliases
ZSH_HIGHLIGHT_STYLES[arg0]='fg=#8CC9A8'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=#8CC9A8,underline'
ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=#8CC9A8,underline'
ZSH_HIGHLIGHT_STYLES[suffix-alias]='fg=#8CC9A8,underline'

# was yellow: reserved words, quoted strings, redirections
ZSH_HIGHLIGHT_STYLES[reserved-word]='fg=#D4B483'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#D4B483'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#D4B483'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]='fg=#D4B483'
ZSH_HIGHLIGHT_STYLES[redirection]='fg=#D4B483'

# was cyan: expansions inside quotes
ZSH_HIGHLIGHT_STYLES[global-alias]='fg=#84F9FC'
ZSH_HIGHLIGHT_STYLES[rc-quote]='fg=#84F9FC'
ZSH_HIGHLIGHT_STYLES[dollar-double-quoted-argument]='fg=#84F9FC'
ZSH_HIGHLIGHT_STYLES[back-double-quoted-argument]='fg=#84F9FC'
ZSH_HIGHLIGHT_STYLES[back-dollar-quoted-argument]='fg=#84F9FC'

# was blue: globs and history expansion. Blue was already glow-free; set
# explicitly so the whole map is in one place.
ZSH_HIGHLIGHT_STYLES[globbing]='fg=#62C8FF'
ZSH_HIGHLIGHT_STYLES[history-expansion]='fg=#62C8FF'

# was magenta: substitution delimiters
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter]='fg=#B07FD0'
ZSH_HIGHLIGHT_STYLES[process-substitution-delimiter]='fg=#B07FD0'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument-delimiter]='fg=#B07FD0'

# was red,bold, which bold-is-bright turned into the coral source colour
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#E0536E,bold'

# was black,bold, which already resolved to this and never glowed
ZSH_HIGHLIGHT_STYLES[comment]='fg=#606870'

# zoxide insists on being the last initialiser; anything sourced after it
# trips its startup "doctor" warning on every shell.
eval "$(zoxide init zsh)"
# alias claude="/Users/hsteinshiromoto/.claude/local/claude"
