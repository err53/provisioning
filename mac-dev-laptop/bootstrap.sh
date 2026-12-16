#!/bin/bash
# Unattended Mac development laptop setup. Asks for your password once, then runs to completion.
#   bash bootstrap.sh            install whatever is missing; never upgrades
#   bash bootstrap.sh --update   also upgrade Brewfile packages, Node LTS and Gemini CLI
set -euo pipefail
cd "$(dirname "$0")"
update=0
case "${1:-}" in
  "") ;;
  --update) update=1 ;;
  *) echo "Usage: bash bootstrap.sh [--update]" >&2; exit 2 ;;
esac
[[ $(uname -sm) == "Darwin arm64" && $EUID != 0 ]] || {
  echo "Run as your normal user in a native Apple Silicon terminal." >&2
  exit 1
}
DOTFILES=${DOTFILES:-https://github.com/err53/dotfiles.git}
# Outside ~/Downloads so macOS privacy prompts don't block an unattended run.
FONT_DIR=${FONT_DIR:-$HOME/BerkeleyMono}

mkdir -p "$HOME/Library/Logs"
log=$(mktemp "$HOME/Library/Logs/mac-dev-laptop.XXXXXX")
echo "Log: $log"
exec > >(tee -a "$log") 2>&1

keepalive=""
finish() {
  local rc=$?
  [[ -z $keepalive ]] || kill "$keepalive" 2>/dev/null || true
  sudo -k 2>/dev/null || true
  local msg="Setup finished"
  [[ $rc == 0 ]] || msg="Setup needs attention. See the log in ~/Library/Logs."
  osascript -e "display notification \"$msg\" with title \"Mac dev laptop\"" >/dev/null 2>&1 || true
  exit "$rc"
}
trap finish EXIT
trap 'echo "Stopped at line $LINENO. Resolve the error and rerun: bash $PWD/bootstrap.sh"' ERR

# The only interactive step: cache sudo once and keep it alive until this script exits.
echo "Enter your Mac password once. Everything after this runs unattended."
sudo -v -p "Password for %u: "
( while kill -0 "$$" 2>/dev/null; do sudo -n true || :; sleep 50; done ) 2>/dev/null &
keepalive=$!
disown "$keepalive"

failed=0
followups=""
followup() { followups+=$'\n'"  - $*"; }

# Homebrew's non-interactive installer also installs Command Line Tools headlessly.
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  installer=$(mktemp)
  curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer"
  NONINTERACTIVE=1 /bin/bash "$installer"
  rm -f "$installer"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
xcode-select -p >/dev/null

# Keep going past a single failed package so config still gets applied; verification reports it.
if [[ $update == 1 ]]; then
  brew bundle install --file=Brewfile || failed=1
  mise use -g node@lts || failed=1
  mise exec -- npm install -g @google/gemini-cli@latest || failed=1
else
  brew bundle install --file=Brewfile --no-upgrade || failed=1
  mise which node >/dev/null 2>&1 || mise use -g node@lts || failed=1
  mise exec -- gemini --version >/dev/null 2>&1 || mise exec -- npm install -g @google/gemini-cli || failed=1
fi

# Dotfiles: the first run applies everything; later runs leave files you edited locally alone.
sync_dotfiles() {
  local src line path
  src=$(chezmoi source-path 2>/dev/null || true)
  if [[ -z $src || ! -d $src/.git ]]; then
    chezmoi init --apply --force "$DOTFILES" || return 1
    return 0
  fi
  chezmoi git -- pull --ff-only --quiet || return 1
  while IFS= read -r line; do
    [[ -n $line ]] || continue
    path=${line:3}
    if [[ ${line:0:1} == " " ]]; then
      chezmoi apply --force "$HOME/$path" || return 1
    else
      followup "~/$path has local edits, so the dotfiles version wasn't applied. Compare: chezmoi diff ~/$path"
    fi
  done < <(chezmoi status)
}
sync_dotfiles || { echo "Dotfiles sync failed."; failed=1; }

mkdir -p "$HOME/Developer/github.com"
if [[ $(defaults read com.apple.finder AppleShowAllFiles 2>/dev/null) != 1 ]]; then
  defaults write com.apple.finder AppleShowAllFiles -bool true
  killall Finder 2>/dev/null || true
fi
if [[ -d "$FONT_DIR" ]]; then
  mkdir -p "$HOME/Library/Fonts"
  find "$FONT_DIR" -type f \( -iname '*.otf' -o -iname '*.ttf' \) -exec cp -n {} "$HOME/Library/Fonts/" \;
fi

# Verification: missing installs fail the run; things only you can do are listed as follow-ups.
brew bundle check --no-upgrade --file=Brewfile || failed=1
mise exec -- node --version || failed=1
mise exec -- gemini --version || failed=1
for cmd in uv gh nvim starship zoxide atuin fzf rg ffind btop chezmoi claude codex code; do
  command -v "$cmd" >/dev/null || { echo "Missing: $cmd"; failed=1; }
done
ssh -G github.com 2>/dev/null | grep -qF '2BUA8C4S2C.com.1password/t/agent.sock' ||
  followup "Another SSH IdentityAgent rule overrides 1Password. Check ~/.ssh/config."
find "$HOME/Library/Fonts" -type f -iname '*berkeley*mono*' 2>/dev/null | grep -qiE '\.(otf|ttf)$' ||
  followup "Put licensed Berkeley Mono OTF/TTF files in $FONT_DIR and rerun."

echo
echo "Follow-ups:"
echo "  - Sign in to 1Password and enable Settings > Developer > SSH agent."
echo "  - Open OrbStack once to finish its setup."
echo "  - Run gh auth login, then sign in to Slack, Claude Code, Codex and the other apps."
echo "  - Open a new terminal to load the shell config.${followups}"
echo "Log: $log"
exit "$failed"
