# desk-setup

Linux tooling for my desk: RGB control for the **Cosmic Byte CB-GK-16 Firefly**
keyboard (USB `04d9:a1cd`, Holtek), plus a
[DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) bar widget
to drive it from the status bar.

OpenRGB doesn't support this keyboard, so `firefly-rgb` talks to it directly
over hidraw. The protocol was verified against USB captures of the Windows
vendor software (see [OpenRGB issue #2641](https://gitlab.com/CalcProgrammer1/OpenRGB/-/issues/2641)).

## Install

```sh
./install.sh
```

Idempotent. It symlinks `firefly-rgb` into `~/.local/bin`, installs the udev
rule (the only step that needs sudo) so no root is required afterwards, and
wires the KeyboardRGB plugin into DankMaterialShell if present.

## Usage

```sh
firefly-rgb wave                      # rainbow wave
firefly-rgb static --color '#00ffcc'  # solid color
firefly-rgb breathe --ci 2            # breathe using palette color 2
firefly-rgb ripple --speed 7          # fastest ripple, cycling palette colors
```

Effects: `static`, `breathe`, `fade`, `getting_off`, `little_stars`, `laser`,
`wave`, `neon`, `raindrop`, `ripple`, `wave2`, `swirl`.
Options: `--color HEX`, `--colors` (7-color palette), `--ci 0-7` (palette
index, 7 = cycle), `--brightness 0-63`, `--speed 1-7`.

## Protocol notes

Three-step sequence on USB interface 2 (no libraries needed, plain hidraw):

1. feature report `30 00 00 00 00 55 aa 00` — session header
2. interrupt OUT, 64 bytes — 7×RGB palette, each channel scaled to 0–63
3. feature report `08 <effect> <brightness> <period> <loop> <ci> c4 3b`

Quirk worth knowing: the color-index byte must be 0–6 — the firmware silently
drops the whole command if it's out of range. Color cycling is the `loop`
byte, not `ci=7`.
