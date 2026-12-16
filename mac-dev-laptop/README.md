# Mac development laptop

For a signed-in administrator on an Apple Silicon Mac with internet access.

1. Review Brewfile and bootstrap.sh. From the [repository root](https://github.com/err53/provisioning), choose **Code → Download ZIP** on GitHub and extract it in Downloads.
2. In Terminal run `cd ~/Downloads/provisioning-main/mac-dev-laptop && bash bootstrap.sh`. If prompted for Command Line Tools, finish installing them and repeat the command. Approve Homebrew interactively.
3. Enter your Git name and email. Sign in to 1Password and enable **Settings → Developer → SSH agent**. Add your public key to GitHub if needed. Existing SSH rules take precedence.
4. Put one licensed set of [Berkeley Mono](https://usgraphics.com/products/berkeley-mono) OTF or TTF files alone in `~/Downloads/BerkeleyMono/`. The installer copies fonts to your user Fonts folder without replacing existing files. Select the font in Rex or VS Code yourself.
5. Rerun after completing pending items. Open a fresh Zsh session and relaunch Finder to see hidden files. Sign in to apps separately. Logs stay in `~/Library/Logs/mac-dev-laptop.*`. Exit status 1 means an error or pending setup. Reruns may refresh Node LTS and Gemini CLI.

For projects use `gh repo clone OWNER/PROJECT ~/Developer/github.com/OWNER/PROJECT` after `gh auth login`. No repositories are cloned automatically.

## Flipper Zero

Once published at https://github.com/err53/provisioning with main as the default branch, copy dev-laptop.txt to the SD card's badusb folder. Connect by USB, approve the keyboard if prompted, select US layout and bring Safari to the foreground. Run the script to open this page. Installation starts only when you run the Terminal command above.
