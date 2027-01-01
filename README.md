# kwin-effect-tritafilter

A KWin (Plasma 6, Wayland) effect that runs a custom GLSL color filter over every
window, loaded from disk and **hot-reloaded on save**. Think `hyprshade`, but for KDE.

The shipped shader is a mild-tritanopia filter (iOS-style matrix) plus vibrance,
saturation, contrast and blue boost — tuned by eye for one specific brain.

Forked from KWin's built-in `colorblindnesscorrection` effect.

## Install (Arch / CachyOS)

```sh
git clone https://github.com/albinhenriksson/kwin-effect-tritafilter.git ~/src/kwin-effect-tritafilter
~/src/kwin-effect-tritafilter/install.sh
```

Log out and back in. The effect shows up under
*System Settings → Desktop Effects → Accessibility → Tritafilter*.

`install.sh`:

- installs build deps (`cmake`, `extra-cmake-modules`, `vulkan-headers`)
- copies the sources to `/usr/local/src/kwin-effect-tritafilter` and builds/installs the plugin
- installs a pacman hook that **rebuilds the plugin after every `kwin` upgrade**
  (KWin's plugin API has no binary compatibility)
- symlinks `~/.config/kwin-tritafilter` → `shaders/` in this repo
- enables the effect and disables KWin's built-in colorblindness correction

Update: `git pull && ./install.sh`. Remove: `./uninstall.sh`.

## Tuning

Edit `shaders/tritafilter.frag` (same file as `~/.config/kwin-tritafilter/tritafilter.frag`)
and save — the screen updates immediately. If the shader fails to compile, the last
working version stays active. Compile errors (the effect's own messages are in Swedish):

```sh
journalctl --user -b -g 'tritafilter|shader'
```

Quick on/off toggle for A/B comparisons (bind it to a shortcut):

```sh
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.toggleEffect tritafilter
```

## How it works

KWin renders each window into an sRGB-encoded RGBA8 offscreen texture. The filter
runs on those values (un-premultiplied), i.e. the same kind of values a
Hyprland/hyprshade screen shader sees, and **before** KWin's color management —
so ICC profiles, EDR, 10-bit output and Night Light still apply on top.

Differences from a Hyprland screen shader: it's per window (the cursor is not
filtered), and fullscreen windows lose direct scanout while the effect is on.

If a KWin upgrade ever happens without a successful rebuild, KWin simply refuses
to load the stale plugin — no crash, colors just go back to normal until
`sudo kwin-tritafilter-rebuild` runs.

`shaders/hyprland/` has the original hyprshade version of the same filter.

## License

GPL-2.0-or-later, as a derivative of KWin.
