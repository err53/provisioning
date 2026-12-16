# Mac development laptop

Unattended setup for an Apple Silicon Mac, signed in as an administrator and online. You only type your password once.

## Flipper Zero

1. Copy `dev-laptop.txt` to the Flipper SD card's `badusb` folder and select the US layout.
2. On the Mac, sign in and leave the desktop idle. Plug in the Flipper. If macOS asks to allow the accessory, click **Allow**.
3. Run `dev-laptop.txt` on the Flipper. It opens Terminal, downloads the `main` branch and starts `bootstrap.sh`.
4. Enter your Mac password when asked. Unplug the Flipper and walk away. A notification appears when setup finishes.

Without a Flipper, run the same command in Terminal:

```sh
d=$(mktemp -d) && curl -fsSL https://github.com/err53/provisioning/archive/refs/heads/main.tar.gz | tar -xz -C "$d" && bash "$d/provisioning-main/mac-dev-laptop/bootstrap.sh"
```

Plugging in the Flipper runs whatever is on `main`, so protect this GitHub account with 2FA.

## What it does

- Installs Command Line Tools and Homebrew non-interactively, then everything in `Brewfile`.
- Installs Node LTS with mise, plus Gemini CLI with npm.
- Adds the shell setup to `~/.zshrc` and SSH through the 1Password agent to `~/.ssh/config`. Existing content is kept.
- Sets Git name and email only if they aren't already set. Override them with `GIT_NAME` and `GIT_EMAIL`.
- Creates `~/Developer/github.com`, shows hidden files in Finder, and installs Berkeley Mono from `~/BerkeleyMono` if it exists.
- Writes a log to `~/Library/Logs/mac-dev-laptop.*`. Exits with status 1 if anything failed to install. Reruns are safe and don't upgrade installed packages.

## Afterward

Sign in to 1Password and enable **Settings → Developer → SSH agent**. Run `gh auth login` and sign in to the other apps. To add Berkeley Mono, copy your licensed OTF or TTF files into `~/BerkeleyMono` and rerun. Clone projects with `gh repo clone OWNER/PROJECT ~/Developer/github.com/OWNER/PROJECT`.
