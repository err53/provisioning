# Mac development laptop

For a signed-in administrator on an Apple Silicon Mac with internet access.

1. Review Brewfile and bootstrap.sh. From the [repository root](https://github.com/err53/provisioning), choose **Code → Download ZIP** on GitHub and extract it in Downloads.
2. In Terminal run `cd ~/Downloads/provisioning-main/mac-dev-laptop && bash bootstrap.sh`. If prompted for Command Line Tools, finish installing them and repeat the command. Approve Homebrew interactively.
3. Enter your Git name and email. Sign in to 1Password and enable **Settings → Developer → SSH agent**. Add your public key to GitHub if needed. Existing SSH rules take precedence.
4. Put one licensed set of [Berkeley Mono](https://usgraphics.com/products/berkeley-mono) OTF or TTF files alone in `~/Downloads/BerkeleyMono/`. The installer copies fonts to your user Fonts folder without replacing existing files. Select the font in Rex or VS Code yourself.
5. Rerun after completing pending items. Open a fresh Zsh session and relaunch Finder to see hidden files. Sign in to apps separately. Logs stay in `~/Library/Logs/mac-dev-laptop.*`. Exit status 1 means an error or pending setup. Reruns may refresh Node LTS and Gemini CLI.

For projects use `gh repo clone OWNER/PROJECT ~/Developer/github.com/OWNER/PROJECT` after `gh auth login`. No repositories are cloned automatically.

## Flipper Zero

Use this instead of the manual ZIP download in step 1.

1. Copy `dev-laptop.txt` to the Flipper SD card's `badusb` folder. Connect over USB, approve the keyboard if prompted and select the US layout.
2. Focus an empty Terminal prompt and run the Flipper script. Check the typed line, then press Enter yourself. To cancel, press Control-C.
3. The command downloads the main branch ZIP into a fresh folder under Downloads, extracts it and lists the Mac setup files. If it fails, stop and retry.
4. Review the files with `less Brewfile bootstrap.sh` in the same Terminal (`:n` switches files and `q` quits). Run `bash bootstrap.sh` when ready. If Command Line Tools are requested, finish installing them and rerun that command here. Continue at step 3 above.
