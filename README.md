# mint-iconify

Make every app on your desktop look like it ships with **Linux Mint**.

`mint-iconify` redraws any app icon in Mint's Mint-Y style: the logo goes on a
Mint tile, cut from a real Mint-Y icon at each size, so the result lines up with
the stock icons pixel for pixel, including Mint's hand-drawn small sizes.
`mint-icons-build` uses it to build a whole icon theme, **Mint-Custom**: Mint-Y
plus all your apps that Mint doesn't draw.

## Styles

| style      | what it looks like                                                     |
|------------|------------------------------------------------------------------------|
| `original` | as on Linux Mint: Mint's own icons as they are, other logos on Mint's light tile |
| `color`    | the artwork keeps its own colours, on a tile in a colour you pick      |
| `tinted`   | the artwork repainted in two tones of the tile's colour                |

Per app you can also knock out a logo's own background colour, flatten it to a
silhouette, make the artwork fill the whole tile (`bleed`), use your own two
gradient ends for the tile, or recolour one of Mint's own icons (a dark folder
for a dark theme, say).

## Try it by hand

```sh
nix run github:KaleniG/mint-iconify -- --style tinted --tile '#262629' --glyph '#d6d7da' in.svg out.png
mint-iconify --mint --style color --tile '#084066' <a Mint-Y icon>.png out.png
mint-iconify --mint --recolor '#4d4e53' <a Mint-Y icon>.png out.png
mint-iconify --help
```

Any format ImageMagick reads works as input: svg, png, webp, avif, ico, xpm…

## Use with Home Manager (flakes)

```nix
# flake.nix
inputs.mint-iconify = {
  url = "github:KaleniG/mint-iconify";
  inputs.nixpkgs.follows = "nixpkgs";
};

# Home Manager (standalone: modules = [ ... ];
# inside NixOS: home-manager.sharedModules = [ ... ];)
inputs.mint-iconify.homeManagerModules.default
```

```nix
programs.mint-icons = {
  enable = true;
  accent = "Aqua";          # folder colour, like Mint's Themes settings
  style = "original";       # default for every app
  customIcons = ./app-icons; # optional: vlc.png, firefox.svg… replace an app's own artwork
  apps = {
    vlc = { };                                    # Mint draws it: used as is
    kitty.alias = "utilities-terminal";           # Mint draws it under another name
    "org.gnome.Nautilus" = { alias = "nemo"; recolor = "#4d4e53"; };
    mullvad-vpn = { style = "color"; tile = "#192e45"; knockout = "#192e45"; };
    osu = { style = "color"; tile = "#ff66aa"; };
  };
};
```

Apps are keyed by their icon name, the `Icon=` line of their `.desktop` file:

```sh
grep -h '^Icon=' /run/current-system/sw/share/applications/*.desktop ~/.local/share/applications/*.desktop
```

The theme is built at login by the `mint-icons` user service. Each drawn icon
is cached (`~/.cache/mint-icons`) under a hash of everything it depends on, so
after the first run only new or changed apps are drawn again and a login with
nothing new takes about a second and leaves the theme untouched. Redraw
everything with `systemctl --user restart mint-icons` after
`rm -rf ~/.cache/mint-icons`.

Apps installed later (Flatpak, web apps…) are picked up at the next login, or
right away with `systemctl --user restart mint-icons`.

## License

MIT. Mint-Y icons are © Linux Mint, GPL-3.0; they are used from your system, not
shipped here.
