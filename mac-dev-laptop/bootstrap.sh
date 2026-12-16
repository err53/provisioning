#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -sm) == "Darwin arm64" && $EUID != 0 ]] || {
  echo "Run as your normal user in a native Apple Silicon terminal." >&2
  exit 1
}
mkdir -p "$HOME/Library/Logs"
log=$(mktemp "$HOME/Library/Logs/mac-dev-laptop.XXXXXX")
echo "Log: $log"
exec > >(tee -a "$log") 2>&1
trap 'echo "Stopped at line $LINENO. Resolve the error and rerun."' ERR

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Complete the Command Line Tools installation, then rerun."
  xcode-select --install
  exit 1
fi
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  installer=$(mktemp)
  trap 'rm -f "$installer"' EXIT
  curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer"
  /bin/bash "$installer"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
brew bundle install --file=Brewfile --no-upgrade
mise use -g node@lts
mise exec node@lts -- npm install -g @google/gemini-cli

append_once() {
  local file=$1 marker=$2
  if ! grep -Fqx "$marker" "$file" 2>/dev/null; then
    printf '\n%s\n' "$marker" >> "$file"
    cat >> "$file"
  fi
}
append_once "$HOME/.zshrc" '# mac-dev-laptop shell' <<'ZSH'
eval "$(/opt/homebrew/bin/brew shellenv)"
eval "$(mise activate zsh)"
source <(fzf --zsh)
eval "$(zoxide init zsh)"
eval "$(atuin init zsh)"
eval "$(starship init zsh)"
ZSH

for field in name email; do
  old=$(git config --global --get "user.$field" || true)
  while true; do
    read -r -p "Git $field${old:+ [keep current]}: " value
    if [[ -n "$value" ]]; then
      git config --global "user.$field" "$value"
      break
    fi
    [[ -z "$old" ]] || break
  done
done
mkdir -p "$HOME/Developer/github.com" "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
append_once "$HOME/.ssh/config" '# mac-dev-laptop SSH' <<'SSH'
Host *
  IdentityAgent "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
SSH
chmod 600 "$HOME/.ssh/config"
defaults write com.apple.finder AppleShowAllFiles -bool true

pending=0
warn() { echo "Pending: $*"; pending=1; }
fonts="$HOME/Downloads/BerkeleyMono"
if [[ -d "$fonts" ]]; then
  mkdir -p "$HOME/Library/Fonts"
  find "$fonts" -type f \( -iname '*.otf' -o -iname '*.ttf' \) -exec cp -n {} "$HOME/Library/Fonts/" \;
fi
if ! find "$HOME/Library/Fonts" -type f -iname '*berkeley*mono*' 2>/dev/null | grep -iE '\.(otf|ttf)$' >/dev/null; then
  warn "Place licensed font files in $fonts and rerun."
fi
brew bundle check --file=Brewfile
mise exec node@lts -- node --version
mise exec node@lts -- gemini --version
for cmd in uv gh nvim starship zoxide atuin fzf claude codex code; do
  command -v "$cmd" || warn "$cmd missing from PATH"
done
agent="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
[[ -S "$agent" ]] || warn "Sign in to 1Password and enable Settings > Developer > SSH agent."
ssh -G github.com 2>/dev/null | grep -F '2BUA8C4S2C.com.1password/t/agent.sock' >/dev/null || warn "Check existing SSH IdentityAgent overrides."
echo "Open a new terminal and relaunch Finder. Log: $log"
exit "$pending"
