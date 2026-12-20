# Home Manager module: a "Mint-Custom" icon theme, Linux Mint's Mint-Y plus every
# app you list redrawn in its style, rebuilt (from cache, so in about a second)
# at every login.
#
# Themes, top to bottom (each inherits the next):
#   Mint-Custom     ~/.local/share/icons, built at login: converted / restyled icons
#   Mint-Aliases    in the Nix store: apps Mint draws under another name (alias)
#   Mint-Y-<accent> folders in the chosen accent; Mint-Y: all of Mint's app icons
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.mint-icons;
  inherit (lib) mkOption types;

  styles = [ "original" "color" "tinted" ];
  accents = [ "" "Aqua" "Blue" "Cyan" "Grey" "Navy" "Orange" "Pink" "Purple" "Red" "Sand" "Teal" "Yaru" ];
  hex = types.strMatching "#[0-9a-fA-F]{6}";

  appOptions = {
    options = {
      style = mkOption {
        type = types.nullOr (types.enum styles);
        default = null;
        description = "Style for this app; null uses {option}`programs.mint-icons.style`.";
      };
      tile = mkOption {
        type = types.nullOr (types.strMatching "#[0-9a-fA-F]{6}(:#[0-9a-fA-F]{6})?");
        default = null;
        example = "#1f1f1f:#0a0a0a";
        description = ''
          Tile (background) colour, needed by the color and tinted styles. Drawn as
          Mint does, a vertical gradient lighter at the top; "#top:#bottom" sets
          both ends yourself.
        '';
      };
      glyph = mkOption {
        type = types.nullOr hex;
        default = null;
        description = "Light tone of the artwork (tinted) or the silhouette colour. Default white.";
      };
      silhouette = mkOption {
        type = types.bool;
        default = false;
        description = "Flatten the artwork to one colour. Only for simple shapes.";
      };
      bleed = mkOption {
        type = types.bool;
        default = false;
        description = "Artwork fills the whole tile, for logos with their own square background.";
      };
      knockout = mkOption {
        type = types.nullOr hex;
        default = null;
        description = "Remove this colour (the logo's own background) from the artwork first.";
      };
      recolor = mkOption {
        type = types.nullOr hex;
        default = null;
        description = "Repaint the coloured parts of a Mint icon (style original only).";
      };
      alias = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "utilities-terminal";
        description = "An existing Mint-Y icon to use for this app, when Mint draws it under another name.";
      };
    };
  };

  styleOf = a: if a.style == null then cfg.style else a.style;
  orDash = v: if v == null then "-" else v;
  flag = b: if b then "1" else "0";

  # One line per app for mint-icons-build (see its --help).
  appLine = n: a:
    "${n} ${styleOf a} ${orDash a.tile} ${orDash a.glyph} ${flag a.silhouette} ${flag a.bleed} "
    + "${orDash a.recolor} ${orDash a.knockout} ${if a.alias == null then n else a.alias}\n";
  appList = pkgs.writeText "mint-app-list" (lib.concatStrings (lib.mapAttrsToList appLine cfg.apps));

  mintTheme = if cfg.accent == "" then "Mint-Y" else "Mint-Y-${cfg.accent}";
  mintYIcons = cfg.package.passthru.mint-y-icons or pkgs.mint-y-icons;
  mintY = "${mintYIcons}/share/icons/Mint-Y";
  aliases = lib.filterAttrs (_: a: a.alias != null) cfg.apps;

  aliasTheme = pkgs.runCommand "mint-aliases" { } ''
    mkdir -p $out
    cd ${mintY}
    ${lib.concatStrings (lib.mapAttrsToList (app: a: ''
      found=
      for f in */*/${lib.escapeShellArg a.alias}.png */*/${lib.escapeShellArg a.alias}.svg; do
        [ -e "$f" ] || continue
        case "$f" in */symbolic/*) continue ;; esac
        found=1
        mkdir -p "$out/$(dirname "$f")"
        ln -s "${mintY}/$f" "$out/$(dirname "$f")/"${lib.escapeShellArg app}".''${f##*.}"
      done
      [ -n "$found" ] || { echo "programs.mint-icons: Mint-Y has no icon named ${a.alias} (alias for ${app})" >&2; exit 1; }
    '') aliases)}
    # Same folder layout as Mint-Y, so its index works unchanged.
    sed -e 's/^Name=.*/Name=Mint-Aliases/' -e 's/^Inherits=.*/Inherits=${mintTheme},Adwaita,gnome,hicolor/' \
      index.theme > $out/index.theme
  '';

  bad = pred: lib.attrNames (lib.filterAttrs pred cfg.apps);
  check = pred: msg: { assertion = bad pred == [ ]; message = "programs.mint-icons.apps: ${lib.concatStringsSep ", " (bad pred)}: ${msg}"; };
in
{
  options.programs.mint-icons = {
    enable = lib.mkEnableOption "the Mint-Custom icon theme (Mint-Y plus your apps redrawn in its style)";

    package = mkOption {
      type = types.package;
      default = pkgs.callPackage ../package.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix { }";
      description = "The mint-iconify package (also put on your PATH, to try a look by hand).";
    };

    accent = mkOption {
      type = types.enum accents;
      default = "";
      example = "Aqua";
      description = "Folder colour, like in Mint's Themes settings. \"\" is Mint's default green.";
    };

    style = mkOption {
      type = types.enum styles;
      default = "original";
      description = ''
        Default style for every app:
        original = as Linux Mint (stock Mint icons, other logos on a light tile);
        color = artwork keeps its colours on a tile in the app's colour;
        tinted = artwork repainted in two tones of the app's colour.
      '';
    };

    apps = mkOption {
      type = types.attrsOf (types.submodule appOptions);
      default = { };
      example = lib.literalExpression ''
        {
          kitty.alias = "utilities-terminal";
          mullvad-vpn = { style = "color"; tile = "#192e45"; knockout = "#192e45"; };
        }
      '';
      description = "Apps to cover, keyed by icon name (the Icon= line of their .desktop file).";
    };

    customIcons = mkOption {
      type = types.nullOr types.path;
      default = null;
      example = lib.literalExpression "./app-icons";
      description = ''
        Folder of artwork that replaces an app's own icon before it is drawn. Name
        each image after the app's icon name: vlc.png, signal.webp, firefox.svg.
      '';
    };

    setTheme = mkOption {
      type = types.bool;
      default = true;
      description = "Make Mint-Custom the GNOME icon theme.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      (check (_: a: styleOf a == "original" && (a.tile != null || a.glyph != null || a.silhouette || a.bleed || a.knockout != null))
        "tile/glyph/silhouette/bleed/knockout need style \"color\" or \"tinted\" (original is Mint's own look)")
      (check (_: a: a.recolor != null && styleOf a != "original")
        "recolor needs style \"original\"")
      (check (_: a: styleOf a != "original" && a.tile == null)
        "styles \"color\" and \"tinted\" need a tile colour")
    ];

    # Mint-Y itself: Mint-Custom and Mint-Aliases inherit Mint-Y-<accent> / Mint-Y,
    # so without it every icon that is not redrawn falls back to Adwaita.
    home.packages = [ cfg.package mintYIcons ];

    xdg.dataFile."icons/Mint-Aliases".source = aliasTheme;

    systemd.user.services.mint-icons = {
      Unit = {
        Description = "Redraw apps without a Linux Mint icon in the Mint-Y style";
        After = [ "graphical-session.target" ];
      };
      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        # Usually a ~1 s cache check; a full redraw stays out of the way of the session.
        Nice = 10;
        IOSchedulingClass = "idle";
        Environment = [
          "XDG_DATA_DIRS=${config.home.profileDirectory}/share:/run/current-system/sw/share:/var/lib/flatpak/exports/share:%h/.local/share/flatpak/exports/share"
        ];
        ExecStart = lib.escapeShellArgs (
          [ "${cfg.package}/bin/mint-icons-build" "--inherits" "Mint-Aliases,${mintTheme},Adwaita,gnome,hicolor" ]
          ++ lib.optionals (cfg.customIcons != null) [ "--custom" "${cfg.customIcons}" ]
          ++ [ "${appList}" ]
        ) + " %C/mint-icons-staging %h/.local/share/icons/Mint-Custom";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    dconf.settings = lib.mkIf cfg.setTheme {
      "org/gnome/desktop/interface".icon-theme = "Mint-Custom";
    };
  };
}
