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
FONTS_REPO=${FONTS_REPO:-err53/fonts}  # private; fetched once gh is signed in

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

# Retry once for flaky downloads, then keep going so config still gets applied; verification reports it.
# Node is pinned to an exact LTS version so only --update moves it.
if [[ $update == 1 ]]; then
  bundle=(--file=Brewfile)
else
  bundle=(--file=Brewfile --no-upgrade)
fi
brew bundle install "${bundle[@]}" || brew bundle install "${bundle[@]}" || failed=1
if [[ $update == 1 ]]; then
  # Resolve the newest LTS release explicitly so an older installed patch isn't reused.
  node_lts=$(mise latest node@lts 2>/dev/null || mise latest node@lts 2>/dev/null || true)
  if [[ -n $node_lts ]]; then
    mise use -g "node@$node_lts" || failed=1
  else
    echo "Couldn't look up the latest Node LTS; Node was not updated."
    failed=1
  fi
  mise exec -- npm install -g @google/gemini-cli@latest || failed=1
else
  mise which node >/dev/null 2>&1 || mise use -g --pin node@lts || failed=1
  mise exec -- sh -c 'command -v gemini' >/dev/null 2>&1 || mise exec -- npm install -g @google/gemini-cli || failed=1
fi

# Dotfiles: the first run applies everything. Later runs update only files chezmoi wrote before and
# that you haven't edited since; anything else is listed as a follow-up.
sync_dotfiles() {
  local src st line path
  src=$(chezmoi source-path 2>/dev/null || true)
  if [[ -z $src || ! -d $src/.git ]]; then
    chezmoi init --apply --force "$DOTFILES" || return 1
    return 0
  fi
  chezmoi git -- pull --ff-only --quiet || {
    followup "Couldn't pull dotfiles. Commit or discard your changes in $src, then rerun."
    return 1
  }
  st=$(chezmoi status) || return 1
  while IFS= read -r line; do
    [[ -n $line ]] || continue
    path=${line:3}
    if [[ ${line:0:1} == " " ]] &&
      [[ ( ! -e $HOME/$path && ! -L $HOME/$path ) || -n $(chezmoi state get --bucket=entryState --key="$HOME/$path") ]]; then
      chezmoi apply --force --recursive=false "$HOME/$path" || return 1
    else
      followup "~/$path differs from your dotfiles and was left alone. Compare: chezmoi diff \"\$HOME/$path\""
    fi
  done <<<"$st"
}
sync_dotfiles || { echo "Dotfiles sync failed."; failed=1; }

mkdir -p "$HOME/Developer/github.com"
if [[ $(defaults read com.apple.finder AppleShowAllFiles 2>/dev/null) != 1 ]]; then
  defaults write com.apple.finder AppleShowAllFiles -bool true
  killall Finder 2>/dev/null || true
fi
has_font() { find "$HOME/Library/Fonts" -type f -iname '*berkeley*mono*' 2>/dev/null | grep -qiE '\.(otf|ttf)$'; }
if ! has_font && gh auth status >/dev/null 2>&1; then
  fonts=$(mktemp -d)
  if gh api "repos/$FONTS_REPO/tarball" | tar -xz -C "$fonts" --strip-components=1; then
    mkdir -p "$HOME/Library/Fonts"
    find "$fonts" -type f \( -iname '*.otf' -o -iname '*.ttf' \) -exec cp -n {} "$HOME/Library/Fonts/" \;
  fi
  rm -rf "$fonts"
  has_font || { echo "Couldn't install Berkeley Mono from $FONTS_REPO."; failed=1; }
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
has_font || followup "Berkeley Mono isn't installed yet. Run gh auth login, then rerun to fetch it from $FONTS_REPO."

echo
echo "Follow-ups:"
echo "  - Sign in to 1Password and enable Settings > Developer > SSH agent."
echo "  - Open OrbStack once to finish its setup."
echo "  - Run gh auth login, then sign in to Slack, Claude Code, Codex and the other apps."
echo "  - Open a new terminal to load the shell config.${followups}"
echo "Log: $log"
exit "$failed"
