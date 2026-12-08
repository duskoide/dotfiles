# Screen Rotate

A Noctalia v5 bar button that switches the laptop panel (`eDP-1`) between
landscape and portrait in niri. Made for playing MajdataPlay in its native
1080×1920 layout.

## Use

The button shows niri's **live** transform (polled every 5 s), not a saved flag:
**Landscape** → click → **Portrait** (highlighted) → click → **Landscape**.
**Rotate !** means niri could not be queried; hover for details.

```sh
noctalia msg plugin pn/screen-rotate:toggle focused toggle     # or portrait / landscape / status
```

It runs `niri msg output eDP-1 transform 90|normal`. This is a runtime change:
on login or any niri config reload, the panel returns to the `transform` in
`../niri/config.kdl`. Edit that line to change the default.

To rotate the other way, set `PORTRAIT = "270"` at the top of `widget.luau`.

## Touch and stylus

There is nothing to toggle for touch. `config.kdl` maps the touchscreen and the
stylus to `eDP-1` (`touch`/`tablet { map-to-output "eDP-1" }`), and niri then
applies that output's current transform to touch coordinates. The mapping
follows each rotation automatically. Without those lines, taps would not rotate.

## Install

Enable it and add `pn/screen-rotate:toggle` to a bar (see the
[collection README](../README.md)):

```sh
noctalia msg plugins source add dotfiles path ~/dotfiles/home-manager/config/noctalia-plugins
noctalia msg plugins enable pn/screen-rotate
```

`install.py` does not include this plugin yet.

## Tests

```sh
nvim --headless -u NONE -l home-manager/config/noctalia-plugins/screen-rotate/tests/widget.lua
noctalia plugins lint home-manager/config/noctalia-plugins/screen-rotate
```
