#!/bin/bash
# Unattended Mac development laptop setup. Asks for your password once, then runs to completion.
# Override defaults with env vars, e.g. GIT_NAME="..." GIT_EMAIL="..." FONT_DIR="..." bash bootstrap.sh
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -sm) == "Darwin arm64" && $EUID != 0 ]] || {
  echo "Run as your normal user in a native Apple Silicon terminal." >&2
  exit 1
}
GIT_NAME=${GIT_NAME:-Jason Huang}
GIT_EMAIL=${GIT_EMAIL:-11780062+err53@users.noreply.github.com}
# Outside ~/Downloads so macOS privacy prompts don't block an unattended run.
FONT_DIR=${FONT_DIR:-$HOME/BerkeleyMono}

mkdir -p "$HOME/Library/Logs"
log=$(mktemp "$HOME/Library/Logs/mac-dev-laptop.XXXXXX")
echo "Log: $log"
exec > >(tee -a "$log") 2>&1

# The only interactive step: cache sudo once and keep it alive until this script exits.
echo "Enter your Mac password once. Everything after this runs unattended."
sudo -v -p "Password for %u: "
( while kill -0 "$$" 2>/dev/null; do sudo -n true; sleep 50; done ) 2>/dev/null &
keepalive=$!; disown "$keepalive"
trap 'kill "$keepalive" 2>/dev/null; sudo -k' EXIT
trap 'echo "Stopped at line $LINENO. Resolve the error and rerun: bash $PWD/bootstrap.sh"' ERR

# Homebrew's non-interactive installer also installs Command Line Tools headlessly.
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  installer=$(mktemp)
  curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer"
  NONINTERACTIVE=1 /bin/bash "$installer"
  rm -f "$installer"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
xcode-select -p >/dev/null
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

# Existing Git identity wins over the defaults.
git config --global --get user.name >/dev/null || git config --global user.name "$GIT_NAME"
git config --global --get user.email >/dev/null || git config --global user.email "$GIT_EMAIL"
mkdir -p "$HOME/Developer/github.com" "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
append_once "$HOME/.ssh/config" '# mac-dev-laptop SSH' <<'SSH'
Host *
  IdentityAgent "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
SSH
chmod 600 "$HOME/.ssh/config"
defaults write com.apple.finder AppleShowAllFiles -bool true

if [[ -d "$FONT_DIR" ]]; then
  mkdir -p "$HOME/Library/Fonts"
  find "$FONT_DIR" -type f \( -iname '*.otf' -o -iname '*.ttf' \) -exec cp -n {} "$HOME/Library/Fonts/" \;
fi

# Verification: missing installs fail the run; things only you can do are listed as follow-ups.
failed=0
brew bundle check --file=Brewfile || failed=1
mise exec node@lts -- node --version || failed=1
mise exec node@lts -- gemini --version || failed=1
for cmd in uv gh nvim starship zoxide atuin fzf claude codex code; do
  command -v "$cmd" || { echo "Missing: $cmd"; failed=1; }
done
ssh -G github.com 2>/dev/null | grep -qF '2BUA8C4S2C.com.1password/t/agent.sock' ||
  echo "Note: an existing SSH IdentityAgent rule overrides 1Password."

echo
echo "Follow-ups:"
echo "  - Sign in to 1Password and enable Settings > Developer > SSH agent."
find "$HOME/Library/Fonts" -type f -iname '*berkeley*mono*' 2>/dev/null | grep -qiE '\.(otf|ttf)$' ||
  echo "  - Put licensed Berkeley Mono OTF/TTF files in $FONT_DIR and rerun."
echo "  - Run gh auth login, then sign in to Slack, Claude Code, Codex and the other apps."
echo "  - Open a new terminal and relaunch Finder."
echo "Log: $log"
if [[ $failed == 0 ]]; then
  osascript -e 'display notification "Setup finished" with title "Mac dev laptop"' || true
else
  osascript -e 'display notification "Setup finished with errors; see the log" with title "Mac dev laptop"' || true
fi
exit "$failed"
