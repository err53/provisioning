# Mac development laptop

Unattended setup for an Apple Silicon Mac, signed in as an administrator and online. You only type your password once.

## Flipper Zero

1. Copy `dev-laptop.txt` to the Flipper SD card's `badusb` folder and select the US layout.
2. On the Mac, sign in and leave the desktop idle. Plug in the Flipper and open `dev-laptop.txt` in Bad USB.
3. If macOS asks to allow the accessory, click **Allow**. Then press Run on the Flipper. It opens Terminal, downloads the `main` branch and starts `bootstrap.sh`.
4. Enter your Mac password when asked. Unplug the Flipper and walk away. A notification appears when setup finishes.

If a Command Line Tools dialog appears, click **Install**, then press a key in Terminal to continue.

Without a Flipper, run the same command in Terminal:

```sh
d=$(mktemp -d) && curl -fsSL https://github.com/err53/provisioning/archive/refs/heads/main.tar.gz | tar -xz -C "$d" && bash "$d/provisioning-main/mac-dev-laptop/bootstrap.sh"
```

Using the Flipper runs whatever is on `main`, so protect this GitHub account with 2FA.

## What it does

- Installs Command Line Tools and Homebrew non-interactively, then everything in `Brewfile`.
- Installs Node LTS with mise, plus Gemini CLI with npm.
- Applies [err53/dotfiles](https://github.com/err53/dotfiles) with chezmoi: zsh, Git, SSH through the 1Password agent, Starship, Neovim and VS Code settings.
- Creates `~/Developer/github.com` and shows hidden files in Finder.
- Installs Berkeley Mono from the private `err53/fonts` repo once `gh auth login` is done. The first run lists this as a follow-up; rerun after signing in.
- Retries the package install once if it fails. Writes a log to `~/Library/Logs/mac-dev-laptop.*` and lists anything left for you to do. Exits with status 1 if something failed to install.

## Reruns and updates

A rerun installs only what's missing and never upgrades. Node stays on the exact LTS version it was installed at. A rerun also pulls the latest dotfiles, but leaves alone any file you've edited locally and lists it instead.

To upgrade the Brewfile packages, Node LTS and Gemini CLI, add `--update` to the same command:

```sh
d=$(mktemp -d) && curl -fsSL https://github.com/err53/provisioning/archive/refs/heads/main.tar.gz | tar -xz -C "$d" && bash "$d/provisioning-main/mac-dev-laptop/bootstrap.sh" --update
```

## Afterward

- Sign in to 1Password and enable **Settings → Developer → SSH agent**.
- Open OrbStack once to finish its setup.
- Run `gh auth login` and sign in to the other apps.
- Rerun after `gh auth login` to install Berkeley Mono.
- Clone projects with `gh repo clone OWNER/PROJECT ~/Developer/github.com/OWNER/PROJECT`.
