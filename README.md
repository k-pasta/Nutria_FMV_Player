# Nutria FMV Player

**Nutria FMV Player** plays interactive movies (`.fmv` and `.fmvpack`) made with [Nutria FMV Maker](https://github.com/k-pasta/Nutria_FMV_Maker): the story's own main menu, its videos with the answers over them, its logic, music, subtitles (in the viewer's language), and a pause menu with saving and loading. It's published under the **GPLv3 license**.

Website, downloads and documentation: **[nutria.rigascg.com](https://nutria.rigascg.com)**

**This is an alpha:** things can break and change.

## Install

Download it from the [releases page](https://github.com/k-pasta/Nutria_FMV_Player/releases).

- **Windows 10 or 11 (64-bit):** unzip it anywhere and start `nutria_fmv_player.exe`.
  - Windows may say "Windows protected your PC", because the program isn't signed. Click **More info**, then **Run anyway**.
  - If it says a `VCRUNTIME` or `MSVCP` file is missing, install Microsoft's [Visual C++ Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe).
- **Linux (experimental):** download the `.AppImage`, allow it to run (`chmod +x`, or Properties > Executable), and start it. Nothing to install; it needs a Linux at least as new as Ubuntu 24.04, Debian 13 or Fedora 40.
  - Or the `.tar.gz`, for Ubuntu 24.04 and its kin: install the libraries, unpack it and start `nutria_fmv_player`:
    `sudo apt install libmpv2 libgtk-3-0t64`

## Keys

| Key | What it does |
|---|---|
| Escape, Space | Pause menu |
| Arrows and Enter, or 1 to 9 | Pick an answer |
| Enter | Go on after a video that waits |
| F, F11 | Full screen |
| Up, Down | Volume |

Found a bug? [Open an issue](https://github.com/k-pasta/Nutria_FMV_Player/issues) with the version, your system and what you did. For more, see the [documentation](https://nutria.rigascg.com/docs/).
