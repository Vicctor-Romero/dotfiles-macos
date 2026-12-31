# Homebrew (also provides completions for what brew installs)
eval "$(/opt/homebrew/bin/brew shellenv)"

# Tab completion: menu you can move through with the arrows, case-insensitive
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

# Listings with icons (eza). The original ls is still available as: command ls
# Outside a terminal (scripts, tools) ls stays the macOS one, because eza
# without a keyboard waits for file names on its input.
ls() {
  if [[ -t 0 ]]; then
    eza --icons --group-directories-first "$@"
  else
    command ls "$@"
  fi
}
alias ll='eza --icons --group-directories-first -l --git --header'
alias la='eza --icons --group-directories-first -la --git --header'
alias lt='eza --icons --group-directories-first --tree --level=2 --git-ignore'

# Prompt
eval "$(starship init zsh)"

# Gray suggestion from your history; accept it with the right arrow
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# Colors the command as you type (red if it does not exist). Must stay last.
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
