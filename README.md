<div align="center">

<img src="assets/logo.png" width="220" alt="HavenGreenSupremacy logo: the winged ASCII figure on a glass app tile, half green, half neon">

# HavenGreenSupremacy

![Clones](https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FItsnotjalan%2Fomarchy-haven-green-supremacy-theme%2Fstats%2Fbadge.json) ![Visitors](https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FItsnotjalan%2Fomarchy-haven-green-supremacy-theme%2Fstats%2Fvisitors-badge.json)

**Two animated ASCII themes for [Omarchy](https://omarchy.org): a neon midnight blue, and the phosphor-green original.**
**Plus seven optional parts, among them a storm on the lock screen and a wall of animated terminals.**

![The night wallpaper intro: a circle of light types out a winged figure in neon ASCII](assets/night-intro.webp)

[What is inside](#what-is-inside) · [How each part works](#1-night-theme) · [**Install**](#install)

</div>

## What is inside

This is the author's current desktop, cut into independent parts. The install command puts in the green theme; the night theme is one more command. Take one of the others, all, or none.

| | Part | What it changes |
|---|---|---|
| 1 | [Night theme](#1-night-theme) | Midnight blue, brilliant white and neon colors, with three animated wallpapers |
| 2 | [Green theme](#2-green-theme) | The phosphor-green original, with its own animated wallpapers |
| 3 | [Terminal wall](#3-terminal-wall) | A star in the bar that opens eight animated terminals |
| 4 | [Terminal look](#4-terminal-look) | A framed prompt with gauges, and a turning DNA |
| 5 | [Bar buttons](#5-bar-buttons) | Two buttons: applications in memory, and system |
| 6 | [Window glow](#6-window-glow) | A halo around the window you are in |
| 7 | [Workspace slide](#7-workspace-slide) | Workspaces slide when you switch |
| 8 | [Lock screen](#8-lock-screen) | A thunderstorm breaks the Omarchy logo, and golden light rebuilds it |
| 9 | [Dock icons](#9-dock-icons) | Dark icons for six apps |

Parts 3 to 9 also work with any other Omarchy theme. Parts 4, 5, 6 and 8 take their colors from the theme in use. So does part 3, except for its picture and its sound bars.

## 1. Night theme

A near-black midnight blue, brilliant white text, and cyan, blue, violet, pink, mint and gold for everything else.

![Night color palette](assets/night-palette.svg)

![The three night wallpapers: white on midnight blue, neon colors, and white on black](assets/night-wallpapers.png)

All three wallpapers are animated: each plays an intro once, then a loop.

**How it works.** In Omarchy the colors belong to the theme, so the night theme, "Haven Night Supremacy", is installed beside the green one, which comes with the repository. Switch whenever you like:

```bash
omarchy theme set "Haven Night Supremacy"
omarchy theme set "Haven Green Supremacy"
```

## 2. Green theme

![The wallpaper intro: a circle of light types out a winged figure in green ASCII](assets/intro.webp)

![Neovim, btop and a file tree in the green theme's colors](preview.png)


![Green color palette](assets/palette.svg)

Near-black greens, a luminous green accent, and a red-orange that keeps errors visible.

| Background | What it is |
|---|---|
| `1-lueur-divine` | Animated, with intro and loop (1920x1080) |
| `2-ascii` | The original still picture (2560x1440), lighter on the battery |
| `3-lueur-noire` | The animated one in pure black and white (1920x1080) |

**How it works.** `colors.toml` holds the palette, and Omarchy generates the colors of the terminal, btop, Neovim, window borders, the bar and more from it. The animation is three files with the same name: a still picture, a 6-second clip in `backgrounds/intros/` and a 12-second clip in `backgrounds/loops/`. Omarchy plays the intro once when the wallpaper is set, then runs the loop. A video used directly as a wallpaper gets no intro, which is why the still is there.

## 3. Terminal wall

![Eight terminals: a knight before a moon, a clock, a donut, a DNA, falling letters, pipes, sound bars and a bonsai](assets/terminal-wall.png)

A star beside the clock opens eight animated terminals on a free workspace: a winged knight in pixel art, a clock, a turning donut, a DNA with the details of your computer, falling letters, pipes, sound bars and a growing bonsai.

| On the star | What happens |
|---|---|
| Click, wall closed | Opens it |
| Click, wall open elsewhere | Takes you there |
| Click, on the wall | Closes it |
| Right-click | Closes it from anywhere |

**How it works.** The star is an Omarchy bar plugin that runs a script called `rice`. You can also type `rice` and `rice stop` in a terminal. The sound bars stay flat until something plays. The picture and the sound bars are green, or neon with the night theme. The wall keeps the processor busy while it is open, so close it on battery.

## 4. Terminal look

![A terminal with the turning DNA, the details of the computer, and a framed prompt with processor and memory gauges](assets/terminal-look.png)

Opening a terminal shows a DNA that turns until you press a key, beside the details of your computer. The prompt sits in a frame with the folder, the Git branch, how long the last command took, and gauges for the processor and memory. A battery warning shows from 20%.

**How it works.** The prompt is a [Starship](https://starship.rs) configuration. The gauges are read straight from Linux each time the prompt is drawn. The DNA needs a window of at least 84 columns and 27 lines; smaller ones skip it.

## 5. Bar buttons

![The memory panel on the left, the system panel on the right](assets/bar-buttons.png)

*The applications in the picture are examples.*

- **Memory** shows how full the memory is. Click it for the applications that use the most, each with a button to close it.
- **System** shows processor, graphics, disk and Wi-Fi signal. Click it for the curves of the last minute.
- Right-click either one to open btop. A value turns to the alert color from 90%.

**How it works.** It is an Omarchy bar plugin that reads the counters Linux already keeps, every 2 seconds. It stops while the bar is hidden or the screen is locked. A small Python script adds up the memory of each application. Closing takes a second click to confirm and asks the application politely first. If it stays open, the button offers to force it, and **forcing loses unsaved work**. The desktop itself is never in the list. It speaks English and French.

## 6. Window glow

![The active window, surrounded by a green halo](assets/window-glow.png)

A halo shows which window has the keyboard, and the others are slightly dimmed. Both fade as you move from one to the other.

**How it works.** It is a Hyprland shadow with no offset, painted in the border color of the current theme. The size, softness, opacity and dimming are the first four settings of `~/.config/hypr/hgs-window-glow.lua`.

## 7. Workspace slide

With `Super + 1`, `Super + 2` and so on, the workspaces slide sideways instead of changing at once.

**How it works.** Omarchy turns this Hyprland animation off, and this part turns it on again. It lasts 0.3 seconds, whatever the distance. To change that, edit `speed` in `~/.config/hypr/hgs-workspace-slide.lua`: it counts in tenths of a second.

## 8. Lock screen

![Pixel lightning breaks the Omarchy logo apart under a clock, then golden light lifts the pieces back into place, here in the night theme's colors](assets/lock-screen.webp)

Rain falls on the Omarchy logo and lightning breaks it up piece by piece. Then the rain freezes in the air, a golden light comes down, and the pieces rise from the ground to rebuild the logo. The whole cycle lasts 30 seconds.

- The time and date are written in the style of the logo, with a line that fills up over the minute.
- Each key makes sparks, the same for every key, so they say nothing about your password.
- A wrong password brings lightning down on the field. The right one ends in a golden light that fades over your desktop.

> **Flashing lights:** this screen has lightning, one bright golden flash every 30 seconds and another when you unlock. With Omarchy's reduced motion on, the storm does not move and unlocking does not flash.

**How it works.** The installer copies the lock screen of *your* Omarchy and applies [a patch](extras/lock-screen/lock.patch) you can read. The password and fingerprint checks stay Omarchy's own. The patch also:

- keeps the screen lit for 65 seconds instead of 5, so you can see the storm;
- plays the Omarchy screensaver over the lock screen when the computer locks by itself. The key that closes it is not typed into the password;
- plays the golden light after the computer is unlocked, so it cannot hold you up.

While it shows, the storm uses about 70% of one processor core (measured on an Intel Tiger Lake laptop). It stops when the screen goes dark. The sky is a small graphics program: `sky.frag` is its source, and `sky.frag.qsb` is the same thing compiled.

**Before you use it:** it is a copy, so it does not receive Omarchy's fixes to its lock screen. Run its install command again after each Omarchy update.

## 9. Dock icons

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
| About 150 MB of free space | The theme and its history. The night theme takes 37 MB more |

**For the wallpaper intro:** background intros must be on (`omarchy theme bg intro enable`), and so must Hyprland animations. Otherwise the wallpaper works but skips its intro.

**For each optional part:**

| Part | Tools it needs | Other conditions |
|---|---|---|
| Night theme | None | The same two conditions for its intro |
| Terminal wall | `foot`, `jq`, `fastfetch`, `cmatrix`, `cava`, `chafa`, `gcc`, and from the AUR `tty-clock`, `pipes.sh`, `cbonsai` | A free workspace between 6 and 10. No command of your own called `rice`. Made on a 1920x1080 screen |
| Terminal look | `starship`, `fastfetch` | Bash as your shell. It replaces your Starship configuration while installed |
| Bar buttons | `jq`, `python3` | The graphics reading needs an **Intel** GPU. The Wi-Fi reading needs a Wi-Fi card. Without them those two show a dash |
| Window glow | None | It replaces your own shadow and dimming settings while installed |
| Workspace slide | None | Hyprland animations turned on |
| Lock screen | `jq`, `patch` | Omarchy's own lock screen in use, not another replacement. The same lock screen code as 4.6.1, or it refuses to install |
| Dock icons | None for Folio, terminal and Deezer. `uv` and `rsvg-convert` for GitHub Desktop and AFFiNE. `curl` and `magick` for Claude Code | Internet. Icons whose tools are missing are skipped |

## Step 1: the themes

> **Careful:** this replaces any theme you already have in `~/.config/omarchy/themes/haven-green-supremacy`.

This downloads both themes and applies the green one:

```bash
omarchy theme install https://github.com/Itsnotjalan/omarchy-haven-green-supremacy-theme
```

Then, for the night theme, add it and switch to it:

```bash
~/.config/omarchy/themes/haven-green-supremacy/extras/install.sh night-theme
```

Change wallpaper with `omarchy theme bg next`. **You can stop here.**

## Step 2: the optional parts

Go to the installer, and see what your computer is missing. This changes nothing:

```bash
cd ~/.config/omarchy/themes/haven-green-supremacy/extras
./install.sh --check
```

Then run only the lines you want. Each part is on as soon as it is installed:

```bash
./install.sh terminal-wall
./install.sh terminal-look
./install.sh bar-buttons
./install.sh window-glow
./install.sh workspace-slide
./install.sh lock-screen
./install.sh dock-icons
```

**For the terminal wall,** install its programs first. If any is missing, the installer stops and prints the exact commands:

```bash
omarchy pkg add cmatrix cava chafa
omarchy pkg aur add tty-clock pipes.sh cbonsai
```

**After the lock screen,** try it while you are at the computer, with your work saved: `omarchy system lock`.

The terminal wall, the glow, the slide and the lock screen each add one line at the end of `~/.config/hypr/hyprland.lua`. Your original is kept beside it as `hyprland.lua.before-hgs`. If Hyprland reports an error in a part, the installer takes it out again. The terminal look adds one line at the end of `~/.bashrc`, and keeps your Starship configuration to put it back later.

## Undo

| To undo | Run |
|---|---|
| One part | `./install.sh --remove <part>`, with the same name as above |
| The theme | Pick another theme, then `omarchy theme remove haven-green-supremacy` |

Remove the parts **before** the theme, because the installer is inside its folder. Before removing the night theme, switch to another one. Removing the dock icons puts back the personal icons you had.

## If something goes wrong

- **The lock screen misbehaves:** press `Ctrl + Alt + F3`, log in, and run `omarchy plugin disable itsnotjalan.lock`. Then restart the computer, which closes what was open.
- **"This Omarchy version has a different lock screen":** your Omarchy has changed since 4.6.1. Nothing was installed. Please open an issue with your version.
- **No intro:** check the two animation conditions above, then run `omarchy theme bg next` until the wallpaper comes back.
- **An icon does not change:** log out and back in.

## Credits

- The ASCII picture comes from [Wallhaven](https://wallhaven.cc/w/og7vpm), uploaded by VizAllAround and tagged *Lords of the Fallen*. The original artist is not named there. The animation and the logo are derived from it. All rights to the picture stay with their owners; if it is yours and you want it credited or removed, please open an issue.
- The donut is after Andy Sloane's [donut.c](https://www.a1k0n.net/2011/07/20/donut-math.html). The other programs of the wall are installed from their own packages, not copied here.
- The lock screen is built from [Omarchy](https://github.com/omacom/omarchy)'s own, under the MIT License.
- App names and logos belong to their owners. This project is not affiliated with any of them.
- The palette was started with Aether. The animation, plugins, icons and scripts were made with Claude Code.
