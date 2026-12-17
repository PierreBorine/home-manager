{
  home.stateVersion = "26.11";

  wayland.windowManager.hyprland.enable = true;

  services.hyprscratch = {
    enable = true;
    configType = "lua";
    settings = {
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
    };
  };

  nmt.script =
    let
      configFile = "home-files/.config/hypr/hyprland.lua";
    in
    ''
      assertFileExists "${configFile}"
      assertFileContent "${configFile}" ${./example-settings.conf}
    '';
}
