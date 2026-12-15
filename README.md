<div align="center">

<img src="assets/logo.png" width="220" alt="HavenGreenSupremacy logo: the winged ASCII figure glowing on a glass app tile">

# HavenGreenSupremacy

**A dark phosphor-green theme for [Omarchy](https://omarchy.org), with an animated ASCII wallpaper.**
**Plus five optional parts: bar buttons, window glow, workspace slide, lock screen and dock icons.**

![The wallpaper intro: a circle of light types out a winged figure in ASCII](assets/intro.gif)

[What is inside](#what-is-inside) · [How each part works](#1-the-theme) · [**Install**](#install)

</div>

![Neovim, btop and a file tree in the theme's colors](preview.png)

## What is inside

This is the author's current desktop, cut into independent parts. Only the theme is installed by default. Take one of the others, all, or none.

| | Part | What it changes |
|---|---|---|
| 1 | [The theme](#1-the-theme) | Colors and animated wallpaper |
| 2 | [Bar buttons](#2-bar-buttons) | Two buttons: applications in memory, and system |
| 3 | [Window glow](#3-window-glow) | A halo around the window you are in |
| 4 | [Workspace slide](#4-workspace-slide) | Workspaces slide when you switch |
| 5 | [Lock screen](#5-lock-screen) | A thunderstorm over the Omarchy logo |
| 6 | [Dock icons](#6-dock-icons) | Dark icons for six apps |

Parts 2 to 6 also work with any other Omarchy theme. Parts 2, 3 and 5 take their colors from the theme in use.

## 1. The theme

![Color palette](assets/palette.svg)

Near-black greens, a luminous green accent, and a red-orange that keeps errors visible.

| Background | What it is |
|---|---|
| `1-lueur-divine` | Animated, with intro and loop (1920x1080) |
| `2-ascii` | The original still picture (2560x1440), lighter on the battery |

**How it works.** `colors.toml` holds the palette, and Omarchy generates the colors of the terminal, btop, Neovim, window borders, the bar and more from it. The animation is three files with the same name: a still picture, a 6-second clip in `backgrounds/intros/` and a 12-second clip in `backgrounds/loops/`. Omarchy plays the intro once when the wallpaper is set, then runs the loop. A video used directly as a wallpaper gets no intro, which is why the still is there.

## 2. Bar buttons

![The memory panel on the left, the system panel on the right](assets/bar-buttons.png)

*The applications in the picture are examples.*

- **Memory** shows how full the memory is. Click it for the applications that use the most, each with a button to close it.
- **System** shows processor, graphics, disk and Wi-Fi signal. Click it for the curves of the last minute.
- Right-click either one to open btop. A value turns to the alert color from 90%.

**How it works.** It is an Omarchy bar plugin that reads the counters Linux already keeps, every 2 seconds. It stops while the bar is hidden or the screen is locked. A small Python script adds up the memory of each application. Closing takes a second click to confirm and asks the application politely first. If it stays open, the button offers to force it, and **forcing loses unsaved work**. The desktop itself is never in the list. It speaks English and French.

## 3. Window glow

![The active window, surrounded by a green halo](assets/window-glow.png)

A halo shows which window has the keyboard, and the others are slightly dimmed. Both fade as you move from one to the other.

**How it works.** It is a Hyprland shadow with no offset, painted in the border color of the current theme. The size, softness, opacity and dimming are the first four settings of `~/.config/hypr/hgs-window-glow.lua`.

## 4. Workspace slide

With `Super + 1`, `Super + 2` and so on, the workspaces slide sideways instead of changing at once.

**How it works.** Omarchy turns this Hyprland animation off, and this part turns it on again. It lasts 0.3 seconds, whatever the distance. To change that, edit `speed` in `~/.config/hypr/hgs-workspace-slide.lua`: it counts in tenths of a second.

## 5. Lock screen

![Rain and lightning break the Omarchy logo apart above the password field](assets/lock-screen.gif)

Rain falls on the Omarchy logo, lightning breaks it up piece by piece, and after 30 seconds it comes back in a burst of light.

> **Flashing lights:** this screen has lightning and one white flash every 30 seconds. With Omarchy's reduced motion on, the storm does not move.

**How it works.** Only the picture is new. The installer copies the lock screen of *your* Omarchy and applies [a patch](extras/lock-screen/lock.patch) you can read. The password and fingerprint checks stay Omarchy's own. The patch also:

- keeps the screen lit for 65 seconds instead of 5, so you can see the storm;
- plays the Omarchy screensaver over the lock screen when the computer locks by itself. The key that closes it is not typed into the password.

**Before you use it:** it is a copy, so it does not receive Omarchy's fixes to its lock screen. Run its install command again after each Omarchy update.

## 6. Dock icons

![File manager, terminal, GitHub Desktop, AFFiNE and Deezer icons](assets/dock-icons.png)

Dark icons for the file manager (Folio), the terminal, GitHub Desktop, AFFiNE, Deezer and Claude Code (not pictured).

**How it works.** They go in your personal icon folder, so they show with every theme. They come from three places:

| Icon | Where it comes from |
|---|---|
| Folio, terminal, Deezer | Drawn for this repository |
| GitHub Desktop, AFFiNE | **Recolored on your computer** from the icons you have. Skipped if the app is not installed |
| Claude Code | Downloaded from [macOSicons](https://macosicons.com), because the drawing belongs to its author |

The other apps keep their own icon. The installer does not change which apps are in your dock.

---

# Install

## Before you start

**For everything:**

| Condition | Why |
|---|---|
| **Omarchy 4** with Hyprland | It was made and tested on **4.6.1** only. Another version may refuse a part |
| A normal user, never `sudo` | Everything goes in your home folder |
| An internet connection | To download the theme |
| About 60 MB of free space | The theme and its history |

**For the wallpaper intro:** background intros must be on (`omarchy theme bg intro enable`), and so must Hyprland animations. Otherwise the wallpaper works but skips its intro.

**For each optional part:**

| Part | Tools it needs | Other conditions |
|---|---|---|
| Bar buttons | `jq`, `python3` | The graphics reading needs an **Intel** GPU. The Wi-Fi reading needs a Wi-Fi card. Without them those two show a dash |
| Window glow | None | It replaces your own shadow and dimming settings while installed |
| Workspace slide | None | Hyprland animations turned on |
| Lock screen | `jq`, `patch` | Omarchy's own lock screen in use, not another replacement. The same lock screen code as 4.6.1, or it refuses to install |
| Dock icons | None for Folio, terminal and Deezer. `uv` and `rsvg-convert` for GitHub Desktop and AFFiNE. `curl` and `magick` for Claude Code | Internet. Icons whose tools are missing are skipped |

## Step 1: the theme

> **Careful:** this replaces any theme you already have in `~/.config/omarchy/themes/haven-green-supremacy`.

```bash
omarchy theme install https://github.com/Itsnotjalan/omarchy-haven-green-supremacy-theme
```

It is applied right away. Change wallpaper with `omarchy theme bg next`. **You can stop here.**

## Step 2: the optional parts

Go to the installer, and see what your computer is missing. This changes nothing:

```bash
cd ~/.config/omarchy/themes/haven-green-supremacy/extras
./install.sh --check
```

Then run only the lines you want. Each part is on as soon as it is installed:

```bash
./install.sh bar-buttons
./install.sh window-glow
./install.sh workspace-slide
./install.sh lock-screen
./install.sh dock-icons
```

**After the lock screen,** try it while you are at the computer, with your work saved: `omarchy system lock`.

The glow, the slide and the lock screen each add one line at the end of `~/.config/hypr/hyprland.lua`. Your original is kept beside it as `hyprland.lua.before-hgs`. If Hyprland reports an error in a part, the installer takes it out again.

## Undo

| To undo | Run |
|---|---|
| One part | `./install.sh --remove <part>`, with the same name as above |
| The theme | Pick another theme, then `omarchy theme remove haven-green-supremacy` |

Remove the parts **before** the theme, because the installer is inside its folder. Removing the dock icons puts back the personal icons you had.

## If something goes wrong

- **The lock screen misbehaves:** press `Ctrl + Alt + F3`, log in, and run `omarchy plugin disable itsnotjalan.lock`. Then restart the computer, which closes what was open.
- **"This Omarchy version has a different lock screen":** your Omarchy has changed since 4.6.1. Nothing was installed. Please open an issue with your version.
- **No intro:** check the two animation conditions above, then run `omarchy theme bg next` until the wallpaper comes back.
- **An icon does not change:** log out and back in.

## Credits

- The ASCII picture comes from [Wallhaven](https://wallhaven.cc/w/og7vpm), uploaded by VizAllAround and tagged *Lords of the Fallen*. The original artist is not named there. The animation and the logo are derived from it. All rights to the picture stay with their owners; if it is yours and you want it credited or removed, please open an issue.
- The lock screen is built from [Omarchy](https://github.com/omacom/omarchy)'s own, under the MIT License.
- App names and logos belong to their owners. This project is not affiliated with any of them.
- The palette was started with Aether. The animation, plugins, icons and scripts were made with Claude Code.
