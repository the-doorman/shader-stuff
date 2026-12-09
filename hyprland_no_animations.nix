{ username, lib, pkgs, ... }:

let
  colors = import ./../env/colors.nix;
  inherit (colors) main_color_1 background_color_1;
  terminal    = "kitty";
  fileManager = "kitty -e yazi";
  menu        = "fuzzel --auto-select";

  mainMod = "SUPER";
  lua = lib.generators.mkLuaInline;
  exec = cmd: lua "hl.dsp.exec_cmd(${builtins.toJSON cmd})";

  mkBind     = key: action:      { _args = [ key action ]; };
  mkBindWith = key: action: opts: { _args = [ key action opts ]; };
  mkEnv      = name: value:      { _args = [ name value ]; };
  mkCurve    = name: def:        { _args = [ name def ]; };

  bezier = x1: y1: x2: y2: {
    type   = "bezier";
    points = [ [ x1 y1 ] [ x2 y2 ] ];
  };

  lockedRepeating = { locked = true; repeating = true; };
  locked          = { locked = true; };

  spinShader = ./../assets/scripts/custom_shader.frag;

  spinToggle = lua ''
    (function()
      local active = false
      return function()
        active = not active
        if active then
          hl.config({ debug = { vfr = false } })
          hl.config({ debug = { damage_tracking = 0 } })
          hl.config({ decoration = { screen_shader = "${spinShader}" } })
        else
          -- remove the shader, but keep full redraws running for a moment
          -- so the last rotated frame gets painted over completely
          hl.config({ decoration = { screen_shader = "" } })
          hl.timer(function()
            if active then return end -- toggled on again in the meantime
            hl.config({ debug = { damage_tracking = 1 } })
            hl.config({ debug = { vfr = true } })
          end, { timeout = 500, type = "oneshot" })
        end
      end
    end)()
  '';

in
{
  imports = [ ./../assets/scripts/workspaces.nix ]; # Workspace-Script
  programs.hyprland.enable = true;
  home-manager.users.${username} = {
    wayland.windowManager.hyprland = {
      enable     = true;
      configType = "lua";
      package = null;
      portalPackage = null;
      settings = {
        monitor = {
          output   = "";
          mode     = "preferred";
          position = "auto";
          scale    = "1.25";
        };
	on = {
	  _args = [
	    "hyprland.start"
	    (lua ''
	      function()
	        hl.exec_cmd("hyprpaper")
	      end
	    '')
	  ];
	};
        env = [
	  (mkEnv "XCURSOR_THEME"    "Adwaita")
          (mkEnv "XCURSOR_SIZE"     "24")
          (mkEnv "HYPRCURSOR_SIZE"  "24")
          (mkEnv "EDITOR"           "vim")
          (mkEnv "TERMINAL"         terminal)
        ];
        config = {
          general = {
            gaps_in  = 0;
            gaps_out = 0;
            border_size = 3;
            col = {
              active_border   = "rgb(${main_color_1})";
              inactive_border = "rgb(${background_color_1})";
            };
            resize_on_border = true;
            allow_tearing    = false;
            layout           = "dwindle";
          };
          decoration = {
            rounding       = 0;
            rounding_power = 1;
            active_opacity   = 1;
            inactive_opacity = 1;
            shadow = {
              enabled      = true;
              range        = 4;
              render_power = 3;
              color        = "rgba(00000000)";
            };
            blur = {
              enabled  = true;
              size     = 4;
              passes   = 4;
              vibrancy = 0.1696;
            };
          };
          animations.enabled = false;
          dwindle.preserve_split = true;
          master.new_status = "master";
          scrolling.fullscreen_on_one_column = true;
          misc = {
            force_default_wallpaper = 0;
            disable_hyprland_logo   = true;
	    disable_splash_rendering = true;
          };
          input = {
            kb_layout  = "de";
            kb_variant = "";
            kb_model   = "";
            kb_options = "";
            kb_rules   = "";
            follow_mouse   = 1;
            accel_profile  = "flat";
            force_no_accel = 0;
            sensitivity = 0.3; # -1.0 - 1.0, 0 means no modification.
            touchpad.natural_scroll = true;
          };
        };
        gesture = {
          fingers   = 3;
          direction = "horizontal";
          action    = "workspace";
        };
        device = {
          name        = "epic-mouse-v1";
          sensitivity = -0.5;
        };
        bind = lib.flatten [
          (mkBind "${mainMod} + Q" (exec terminal))
          (mkBind "${mainMod} + C" (lua "hl.dsp.window.close()"))
          (mkBind "${mainMod} + SHIFT + M" (exec "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
          (mkBind "${mainMod} + E" (exec fileManager))
          (mkBind "${mainMod} + V" (lua ''hl.dsp.window.float({ action = "toggle" })''))
          (mkBind "${mainMod} + R" (exec menu))

	  (mkBind "${mainMod} + L" (exec "hyprlock"))
	  (mkBind "${mainMod} + S" (exec "systemctl suspend"))

	  # replace the bluetui line (which also had a stray tab indent):
	  (mkBind "${mainMod} + B" (exec "${terminal} -e ${lib.getExe pkgs.bluetui}"))

          (mkBind "CTRL + SHIFT + O" spinToggle)
	  # add e.g. below the media keys / anywhere in the bind list:
	  (mkBind "Print" (exec ''${lib.getExe pkgs.hyprshot} -m region -o "$HOME/Pictures/Screenshots"''))

	  # Workspace auf anderen Monitor verschieben
	  (mkBind "${mainMod} + W" (exec "${lib.getExe pkgs.fish} -c hypr-ws-move"))

          (mkBind "${mainMod} + P" (lua "hl.dsp.window.pseudo()"))
          (mkBind "${mainMod} + J" (lua ''hl.dsp.layout("togglesplit")'')) # dwindle only
          # Move focus with mainMod + arrow keys
          (map
            (dir: mkBind "${mainMod} + ${dir}" (lua ''hl.dsp.focus({ direction = "${dir}" })''))
            [ "left" "right" "up" "down" ])
          # Switch workspaces / move windows to workspaces (1-10, 10 is on key 0)
          (map
            (i:
              let
                key = toString (lib.mod i 10);
                ws  = toString i;
              in [
                (mkBind "${mainMod} + ${key}"         (lua "hl.dsp.focus({ workspace = ${ws} })"))
                (mkBind "${mainMod} + SHIFT + ${key}" (lua "hl.dsp.window.move({ workspace = ${ws} })"))
              ])
            (lib.range 1 10))
          # Special workspace (scratchpad)
          (mkBind "${mainMod} + SHIFT + S"         (lua ''hl.dsp.workspace.toggle_special("magic")''))
          (mkBind "${mainMod} + SHIFT + S" (lua ''hl.dsp.window.move({ workspace = "special:magic" })''))
          # Scroll through existing workspaces with mainMod + scroll
          (mkBind "${mainMod} + mouse_down" (lua ''hl.dsp.focus({ workspace = "e+1" })''))
          (mkBind "${mainMod} + mouse_up"   (lua ''hl.dsp.focus({ workspace = "e-1" })''))
          # Move/resize windows with mainMod + LMB/RMB and dragging
          (mkBindWith "${mainMod} + mouse:272" (lua "hl.dsp.window.drag()")   { mouse = true; })
          (mkBindWith "${mainMod} + mouse:273" (lua "hl.dsp.window.resize()") { mouse = true; })
          # Volume / brightness
          (mkBindWith "XF86AudioRaiseVolume"  (exec "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+") lockedRepeating)
          (mkBindWith "XF86AudioLowerVolume"  (exec "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")      lockedRepeating)
          (mkBindWith "XF86AudioMute"         (exec "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")     lockedRepeating)
          (mkBindWith "XF86AudioMicMute"      (exec "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")   lockedRepeating)
          (mkBindWith "XF86MonBrightnessUp"   (exec "brightnessctl -e4 -n2 set 5%+")                  lockedRepeating)
          (mkBindWith "XF86MonBrightnessDown" (exec "brightnessctl -e4 -n2 set 5%-")                  lockedRepeating)
          # Media keys (needs playerctl)
          (mkBindWith "XF86AudioNext"  (exec "playerctl next")       locked)
          (mkBindWith "XF86AudioPause" (exec "playerctl play-pause") locked)
          (mkBindWith "XF86AudioPlay"  (exec "playerctl play-pause") locked)
          (mkBindWith "XF86AudioPrev"  (exec "playerctl previous")   locked)
        ];
        window_rule = [
          {
            name  = "suppress-maximize-events";
            match.class = ".*";
            suppress_event = "maximize";
          }
          {
            name = "fix-xwayland-drags";
            match = {
              class      = "^$";
              title      = "^$";
              xwayland   = true;
              float      = true;
              fullscreen = false;
              pin        = false;
            };
            no_focus = true;
          }
          {
            name  = "move-hyprland-run";
            match.class = "hyprland-run";
            move  = "20 monitor_h-120";
            float = true;
          }
        ];
      };
    };
  };
}
