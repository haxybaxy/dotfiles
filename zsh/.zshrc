ZLE_RPROMPT_INDENT=0

autoload -Uz compinit
compinit

# For lazygit and other apps to find config
export XDG_CONFIG_HOME="$HOME/.config"

# Preferred terminal for local and remote sessions
if [[ -n $SSH_CONNECTION ]]; then
  export TERM='xterm-256color'
fi

alias clod="claude"

# Better ls
alias ls="lsd"

alias cm="cmatrix"

# Activate and deactivate venv
alias av="source .venv/bin/activate"
alias dav="deactivate"

# Better cat
alias cat="bat"

# Fzf (completion + key bindings: Ctrl+R history, Ctrl+T files, Alt+C cd)
source <(fzf --zsh)

# Vim alias
alias v="nvim"
alias vim="nvim"

export EDITOR="nvim"
export VISUAL="nvim"


# Lazygit alias
alias lg="lazygit"

# Env variables
[ -f ~/.env.local.zsh ] && source ~/.env.local.zsh

bindkey -e
bindkey '^[[1;3C' forward-word
bindkey '^[[1;3D' backward-word

# Edit command in nvim
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^G' edit-command-line

# Take out and bring back programs
function fancy-ctrl-z() {
  if [[ -z $BUFFER ]]; then
    BUFFER="fg"
    zle accept-line
  else
    zle push-input
    zle clear-screen
  fi
}

zle -N fancy-ctrl-z
bindkey '^Z' fancy-ctrl-z

# Fzf ignore paths
export FZF_ALT_C_OPTS="
  --walker-skip .git,node_modules,target,Library,Applications,Music
  --preview 'tree -C {}'"

# Fzf Ctrl+R history search: preview full command, toggle with Ctrl+/
export FZF_CTRL_R_OPTS="
  --preview 'echo {}' --preview-window down:3:hidden:wrap
  --bind 'ctrl-/:toggle-preview'"

# Carapace
export CARAPACE_BRIDGES='zsh,bash'
zstyle ':completion:*' format $'\e[2;37mCompleting %d\e[m'
source <(carapace _carapace)

# NVM, loaded lazily: the default Node goes on PATH now, and nvm itself (~300 ms) only
# loads the first time `nvm` runs or its completion lists versions (nvm_ls).
export NVM_DIR="$HOME/.nvm"
_nvm_load() { unfunction nvm nvm_ls _nvm_load; source /opt/homebrew/opt/nvm/nvm.sh; }
nvm() { _nvm_load && nvm "$@"; }
nvm_ls() { _nvm_load && nvm_ls "$@"; }
() {
  # The default alias is a version prefix such as "22"; nvm picks the newest match.
  local want
  [[ -r $NVM_DIR/alias/default ]] && want=$(<$NVM_DIR/alias/default)
  local -a found=($NVM_DIR/versions/node/v${want#v}*(N/nOn))
  if (( ! $#found )) || [[ $want != [0-9v]* ]]; then
    _nvm_load # an alias like lts/* or node: let nvm resolve it
    return
  fi
  export NVM_BIN=$found[1]/bin NVM_INC=$found[1]/include/node
  # Like nvm: swap an inherited nvm Node entry in place, otherwise put it first.
  local i=${path[(i)$NVM_DIR/versions/node/*/bin]}
  if (( i <= $#path )); then path[i]=$NVM_BIN; else path=($NVM_BIN $path); fi
}
[ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"

# Syntax highlight
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Auto suggestions
DEJA_CYCLE_KEY= # leave Tab to zsh completion (all options) instead of cycling deja's ghost text
if [[ -r "$HOME/.local/share/deja/init.zsh" ]]; then source "$HOME/.local/share/deja/init.zsh"; else eval "$(deja init zsh)"; fi

# Path config
export PATH="$HOME/.local/bin:$PATH"

# Better cd
if [[ "$CLAUDECODE" != "1" ]]; then
    eval "$(zoxide init --cmd cd zsh)"
fi


# Better history (native zsh history powers fzf Ctrl+R)
HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=100000
setopt extended_history      # save timestamp and duration for each command
setopt hist_ignore_all_dups  # drop older duplicates so fzf shows each command once
setopt hist_ignore_space     # don't record commands prefixed with a space
setopt hist_reduce_blanks    # trim redundant whitespace before saving
setopt hist_verify           # show a recalled command before running it
setopt share_history         # write each command as it runs and read other sessions' (also covers append/inc_append)
setopt no_beep

# Starship prompt
eval "$(starship init zsh)"

# Notify command
notify() {
  "$@"
  afplay /System/Library/Sounds/Glass.aiff
}

autoload -U add-zsh-hook

auto_activate_venv() {
    local venv_path="$PWD/.venv"

    if [[ -f "$venv_path/bin/activate" ]]; then
        if [[ "$VIRTUAL_ENV" != "$venv_path" ]]; then
            source "$venv_path/bin/activate"
        fi
    elif [[ -n "$VIRTUAL_ENV" ]]; then
        deactivate 2>/dev/null
    fi
}

add-zsh-hook chpwd auto_activate_venv
auto_activate_venv

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi

export PATH="$HOME/.local/share/rex/amber/bin:$PATH"

# Completions these tools generate themselves (carapace has none for them). Each is
# cached and only regenerated when the tool's binary changes, e.g. after an update.
zmodload -F zsh/stat b:zstat
() {
  local dir=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/completions cmd bin stamp
  local -A gen=(
    codex     'codex completion zsh'
    tailscale 'tailscale completion zsh'
    rex       'rex completion zsh'
    amber     'amber completion zsh'
  )
  mkdir -p $dir
  fpath=($dir $fpath)
  for cmd in ${(k)gen}; do
    bin=${commands[$cmd]:A}
    [[ -n $bin ]] || continue
    stamp="$bin $(zstat +mtime $bin)"
    if [[ ! -s $dir/_$cmd || ! -r $dir/.$cmd.stamp || "$(<$dir/.$cmd.stamp)" != "$stamp" ]]; then
      ${(z)gen[$cmd]} >| $dir/_$cmd 2>/dev/null && print -r -- $stamp >| $dir/.$cmd.stamp
    fi
    [[ -s $dir/_$cmd ]] && autoload -Uz _$cmd && compdef _$cmd $cmd
  done
}

# Download YouTube videos as H.264 MP4 using Chrome cookies
alias ytd='yt-dlp --cookies-from-browser chrome -f "bv+ba/b" -S "res,vcodec:h264,acodec:m4a" --merge-output-format mp4 -o "%(title)s [%(id)s].%(ext)s"'
