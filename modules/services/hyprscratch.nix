{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.services.hyprscratch;
in
{
  meta.maintainers = [ lib.maintainers.pierreborine ];

  imports = [
    (lib.mkRemovedOptionModule [ "services" "hyprscratch" "systemdTarget" ] ''
      The systemd service was removed, Hyprscratch now starts its daemon through its lua helper.
    '')
  ];

  options.services.hyprscratch = {
    enable = lib.mkEnableOption "Hyprscratch, improved scratchpad functionality for Hyprland";

    package = lib.mkPackageOption pkgs "hyprscratch" { nullable = true; };

    configType = lib.mkOption {
      type = lib.types.enum [
        "hyprlang"
        "lua"
      ];
      inherit
        (lib.hm.deprecations.mkStateVersionOptionDefault {
          inherit (config.home) stateVersion;
          since = "27.05";
          optionPath = [
            "services"
            "hyprscratch"
            "configType"
          ];
          legacy.value = "hyprlang";
          current.value = "lua";
        })
        default
        defaultText
        ;
      description = ''
        The type of configuration to generate.

        - `hyprlang` writes {file}`$XDG_CONFIG_HOME/hypr/hyprconf.conf`.
        - `lua` writes in {file}`$XDG_CONFIG_HOME/hypr/hyprland.lua`.

        Configuration with hyprlang is deprecated, it is recommended that you
        migrate your config to the new lua one.

        > [!TIP]
        > Multiple options which where previously strings now are attribute sets.
        > (examples: `global_options`, `global_rules`, scratchpads' `options` and `rules`)
      '';
    };

    settings = lib.mkOption {
      type =
        with lib.types;
        let
          valueType =
            nullOr (oneOf [
              bool
              int
              float
              str
              path
              (attrsOf valueType)
              (listOf valueType)
            ])
            // {
              description = "Hyprscratch configuration value";
            };
        in
        valueType;
      default = { };
      description = ''
        Hyprscratch configuration written in Nix.
      '';
      # FIXME: bad example in groups.tui
      example = lib.literalExpression ''
        daemon = {
          clean = true;
          eager = true;
        };
        global_options.persist = true;
        global_rules.size = [1280 720];

        scratchpads = {
          term = {
            title = "terminal";
            command = "alacritty --title terminal";
            rules.size = [700 800];
          };
          browser = {
            class = "firefox";
            command = "firefox";
            options = {
              special = true;
              monitor = "1";
            };
          };
        };

        groups = {
          tui = {
            # "term";
            btop = {
              title = "btop";
              command = "alacritty --title btop";
              options = {
                persist = true;
                pin = true;
              };
              rules = {
                size = [700 800];
                move = [0 0];
              };
            };
          };
        };
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      (lib.hm.assertions.assertPlatform "services.hyprscratch" pkgs lib.platforms.linux)
    ];

    home.packages = lib.mkIf (cfg.package != null) [ cfg.package ];

    xdg.configFile."hypr/hyprscratch.conf" =
      lib.mkIf (cfg.configType == "hyprlang" && cfg.settings != { })
        {
          # Hyprscratch resolves a group's `name` only against scratchpads defined above it.
          text =
            let
              groups = lib.filterAttrs (name: _: lib.hasPrefix "group:" name) cfg.settings;
            in
            lib.hm.generators.toHyprconf { attrs = removeAttrs cfg.settings (lib.attrNames groups); }
            + lib.hm.generators.toHyprconf { attrs = groups; };
        };

    xdg.configFile."hypr/hyprscratch.lua" = lib.mkIf (cfg.configType == "lua") {
      source = "${cfg.package}/share/hypr/hyprscratch.lua";
    };

    wayland.windowManager.hyprland = lib.mkIf (cfg.configType == "lua" && cfg.settings != { }) {
      settings.hsc._var = lib.generators.mkLuaInline "require('hyprscratch')";

      extraConfig = ''
        hsc.setup(${lib.generators.toLua { } cfg.settings})
      '';
    };
  };
}
