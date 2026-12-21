{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  withNiri = osConfig.programs.niri.enable;
  inherit (config.palette) colors;

  calendarCss = pkgs.writeText "calendar.css" ''
    * {
      font-family: "JetBrainsMono Nerd Font Propo";
      font-size: 14px;
    }

    window {
      background-color: ${colors.background};
      border: 1px solid ${colors.border};
    }

    calendar {
      background-color: transparent;
      color: ${colors.foreground};
      border: none;
      padding: 4px;
    }

    calendar.header {
      background: transparent;
      border: none;
      font-weight: bold;
    }

    calendar.button {
      color: ${colors.foreground-disabled};
      background: transparent;
      border: none;
      box-shadow: none;
    }

    calendar.button:hover {
      color: ${colors.foreground};
    }

    calendar.highlight {
      color: ${colors.foreground-disabled};
      font-weight: normal;
    }

    calendar:indeterminate {
      color: ${colors.border};
    }

    calendar:selected {
      background-color: transparent;
      color: ${colors.primary};
      font-weight: bold;
    }
  '';

  privacyStatus = pkgs.writeShellApplication {
    name = "privacy-status";
    runtimeInputs = with pkgs; [
      jq
      pipewire
    ];
    # The jq filter's $variables are meant for jq, not the shell.
    excludeShellChecks = [ "SC2016" ];
    text = ''
      pw-dump | jq -c '
        [.[] | select(.type == "PipeWire:Interface:Node")] as $nodes
        | [.[] | select(.type == "PipeWire:Interface:Link") | .info] as $links
        | [$nodes[] | .id as $id | .info.props as $props
          | select(.info.state == "running" and $props."stream.monitor" != true)
          | if $props."media.class" == "Stream/Input/Audio" then "microphone"
            elif $props."media.class" == "Stream/Input/Video" then
              $links[] | select(."input-node-id" == $id) | ."output-node-id" as $source
              | if any($nodes[]; .id == $source and .info.props."device.api") then "camera" else "screen" end
            else empty end
          | {app: ($props."application.name" // $props."node.name" // "unknown" | ascii_downcase), device: .}]
        | group_by(.app)
        | map("\(.[0].app): \([.[].device] | unique | join(", "))")
        | if length > 0 then {text: "<span size=\"12pt\"></span>", tooltip: join("\n")} else {text: ""} end
      '
    '';
  };

  doNotDisturbStatus = pkgs.writeShellApplication {
    name = "do-not-disturb-status";
    runtimeInputs = with pkgs; [
      gnugrep
      mako
    ];
    text = ''
      if makoctl mode | grep -qx do-not-disturb; then
        echo '{"tooltip": "Do not disturb on", "class": "activated"}'
      else
        echo '{"tooltip": "Do not disturb off", "class": "deactivated"}'
      fi
    '';
  };

  systemStats = pkgs.writeShellApplication {
    name = "system-stats";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      readonly levels=4
      readonly idle_percent=10
      readonly warning_percent=70
      readonly critical_percent=90
      readonly interval_seconds=5
      readonly kib_per_gib=1048576

      readonly idle_color='${colors.info}'
      readonly active_color='${colors.success}'
      readonly inactive_color='${colors.border}'
      readonly warning_color='${colors.warning}'
      readonly critical_color='${colors.error}'

      # Dots of a bar for the usage percentage $1, filled from the first one.
      bar() {
        local percent=$1 filled=$((($1 * levels + 50) / 100)) color=$active_color dot
        if (( percent >= critical_percent )); then
          color=$critical_color
        elif (( percent >= warning_percent )); then
          color=$warning_color
        elif (( percent <= idle_percent )); then
          color=$idle_color
        fi
        for (( dot = 1; dot <= levels; dot++ )); do
          (( dot <= filled )) || color=$inactive_color
          printf "<span foreground='%s'>●</span>" "$color"
        done
      }

      gib() {
        local tenths=$(($1 * 10 / kib_per_gib))
        echo "$((tenths / 10)).$((tenths % 10))"
      }

      read_cpu() {
        read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
        total=$((user + nice + system + idle + iowait + irq + softirq + steal))
        busy=$((total - idle - iowait))
      }

      report() {
        prev_busy=$busy
        prev_total=$total
        read_cpu
        delta=$((total - prev_total))
        (( delta > 0 )) || delta=1
        cpu=$((100 * (busy - prev_busy) / delta))

        while read -r key value _; do
          case "$key" in
            MemTotal:) mem_total=$value ;;
            MemAvailable:) mem_available=$value ;;
            SwapTotal:) swap_total=$value ;;
            SwapFree:) swap_free=$value ;;
          esac
        done < /proc/meminfo
        mem_used=$((mem_total - mem_available))
        mem=$((100 * mem_used / mem_total))


        # One line per bar; the module rotates them into columns, CPU left and memory right.
        printf '{"text": "%s\\n%s", "tooltip": "CPU: %s%%\\nMemory: %s / %s GiB (%s%%)\\nSwap: %s / %s GiB"}\n' \
          "$(bar "$cpu")" "$(bar "$mem")" \
          "$cpu" \
          "$(gib "$mem_used")" "$(gib "$mem_total")" "$mem" \
          "$(gib $((swap_total - swap_free)))" "$(gib "$swap_total")"
      }

      # Starting from zero makes the first report show the average CPU usage since boot.
      busy=0
      total=0
      report
      while sleep "$interval_seconds"; do
        report
      done
    '';
  };
in
{
  home.packages = with pkgs; [
    brightnessctl
    networkmanagerapplet
    pavucontrol
    # pwvucontrol
  ];

  programs.waybar = {
    enable = true;
    settings = {
      mainBar = with lib; {
        # See Waybar configuration for more options:
        # https://github.com/Alexays/Waybar/wiki/Configuration

        ipc = true;

        reload_style_on_change = true;
        layer = "top";
        position = "left";
        width = 20;
        spacing = 12;

        margin-left = 6;
        margin-top = 6;
        margin-bottom = 6;

        include = [ "~/.config/waybar/modules.json" ];

        modules-left = [
          "clock"
          "custom/stats"
        ];

        modules-center = mkIf withNiri [
          "niri/workspaces"
        ];

        modules-right = mkMerge [
          (mkIf withNiri [
            "niri/language"
          ])
          [
            "custom/privacy"
            "pulseaudio#input"
            "pulseaudio#output"
            "backlight"
            "network"
            "bluetooth"
            "custom/do-not-disturb"
            "idle_inhibitor"
            "battery"
          ]
        ];

        idle_inhibitor = {
          format = "<span size='12pt'>󰅶</span>";
          tooltip = true;
          tooltip-format-activated = "Idle inhibited";
          tooltip-format-deactivated = "Idle allowed";
        };

        backlight = {
          format = "{icon}";
          format-icons = [
            "<span size='12pt'></span>"
            "<span size='12pt'></span>"
            "<span size='12pt'></span>"
            "<span size='12pt'></span>"
            "<span size='12pt'></span>"
          ];

          tooltip = true;
          tooltip-format = "Brightness: {percent}%";
          interval = 1;

          reverse-scrolling = true;
          smooth-scrolling-threshold = 1;

          on-scroll-up = "swayosd-client --brightness +1";
          on-scroll-down = "swayosd-client --brightness -1";

          on-click-right = "brightnessctl";
        };

        battery = {
          interval = 5;
          states = {
            full = 100;
            low = 30;
            critical = 15;
          };

          format = "{icon}";
          format-icons = [
            "<span size='12pt'>󰁺</span>"
            "<span size='12pt'>󰁻</span>"
            "<span size='12pt'>󰁼</span>"
            "<span size='12pt'>󰁽</span>"
            "<span size='12pt'>󰁾</span>"
            "<span size='12pt'>󰁿</span>"
            "<span size='12pt'>󰂀</span>"
            "<span size='12pt'>󰂁</span>"
            "<span size='12pt'>󰂂</span>"
            "<span size='12pt'>󰁹</span>"
          ];

          format-charging = "<span size='12pt'>󰂄</span>";
          format-plugged = "<span size='12pt'>󰚥</span>";
          format-critical = "<span size='12pt'>󰂃</span>";

          tooltip = true;
          tooltip-format = "Charge: {capacity}%";
          tooltip-format-charging = "Charging: {capacity}%";
        };

        bluetooth = {
          interval = 5;

          format-on = "<span size='12pt'>󰂯</span>";
          format-off = "<span size='12pt'>󰂲</span>";
          format-disabled = "<span size='12pt'>󰂲</span>";
          format-connected = "<span size='12pt'>󰂱</span>";
          format-no-controller = "<span size='12pt'>󰂯</span>";

          tooltip = true;
          tooltip-format = "{device_enumerate}";
          tooltip-format-enumerate-connected = "{device_alias}";
          tooltip-format-enumerate-connected-battery = "{device_alias}\nBattery: {device_battery_percentage}%";

          on-click = "rfkill toggle bluetooth";
          on-click-right = "blueman-manager";
        };

        "custom/stats" = {
          exec = lib.getExe systemStats;
          return-type = "json";
          format = "<span size='7pt' line_height='0.7' letter_spacing='2048'>{}</span>";
          rotate = 90;
        };

        clock = {
          interval = 1;
          format = "{:%H\n<span foreground='${colors.foreground-disabled}'>──</span>\n%M}";
          justify = "center";
          tooltip = true;
          tooltip-format = "{:%A, %d %B %Y\n%H:%M:%S}";
          on-click = toString (
            pkgs.writeShellScript "calendar-toggle" ''
              pkill -f 'yad --calendar' || exec ${pkgs.yad}/bin/yad --calendar --title=Calendar \
                --no-buttons --close-on-unfocus --undecorated --skip-taskbar --borders=12 \
                --css=${calendarCss}
            ''
          );
        };

        network = {
          format-icons = {
            wifi = [
              "<span size='10pt'>󰤯</span>"
              "<span size='10pt'>󰤟</span>"
              "<span size='10pt'>󰤢</span>"
              "<span size='10pt'>󰤥</span>"
              "<span size='10pt'>󰤨</span>"
            ];
            ethernet = "<span size='10pt'>󰈀</span>";
            disabled = "<span size='10pt'>󰤭</span>";
            disconnected = "<span size='10pt'>󰤩</span>";
          };

          format-wifi = "{icon}";
          format-ethernet = "{icon}";
          format-disconnected = "{icon}";
          format-disabled = "{icon}";

          interval = 5;
          tooltip-format = "{essid}\t{gwaddr}";
          tooltip = true;
          max-length = 20;

          on-click = "rfkill toggle wifi";
          on-click-right = "nm-connection-editor";
        };

        "niri/workspaces" = {
          on-click = "activate";
          format = "{icon}";
          format-icons = {
            default = "󰄰";
            active = "󰄯";
          };
        };

        "niri/language" = {
          format = "{}";
          format-en = "us";
          format-es = "es";
          tooltip = true;
          on-click = "niri msg action switch-layout next";
        };

        "pulseaudio#input" = {
          format = "{format_source}";
          format-source = "<span size='12pt'>󰍬</span>";
          format-source-muted = "<span size='12pt'>󰍭</span>";

          tooltip = true;
          tooltip-format = "{desc}";

          scroll-step = 0; # disable scrolling

          on-click = "swayosd-client --input-volume mute-toggle";
          on-click-right = "pavucontrol";
        };

        "pulseaudio#output" = {
          format = "{icon}";
          format-icons = [
            "<span size='12pt'>󰕿</span>"
            "<span size='12pt'>󰖀</span>"
            "<span size='12pt'>󰕾</span>"
          ];
          format-muted = "<span size='12pt'>󰝟</span>";

          tooltip = true;
          tooltip-format = "Volume: {volume}%\n{desc}";
          interval = 1;

          reverse-scrolling = true;
          smooth-scrolling-threshold = 1;

          on-scroll-up = "swayosd-client --output-volume +1";
          on-scroll-down = "swayosd-client --output-volume -1";

          on-click = "swayosd-client --output-volume mute-toggle";
          on-click-right = "pavucontrol";
        };

        "custom/do-not-disturb" = {
          exec = lib.getExe doNotDisturbStatus;
          return-type = "json";
          format = "<span size='12pt'>󰍶</span>";
          interval = "once";
          signal = 8;
          on-click = "makoctl mode -t do-not-disturb; pkill -RTMIN+8 waybar";
        };

        "custom/privacy" = {
          exec = lib.getExe privacyStatus;
          return-type = "json";
          interval = 2;
        };

        "pulseaudio/slider" = {
          min = 0;
          max = 100;
          orientation = "vertical";
        };
      };
    };

    style = ''
      * {
        font-family: "JetBrainsMono Nerd Font Propo";
        font-size: 14px;
        border-radius: 8;
        box-shadow: none;
        color: ${config.palette.colors.foreground};
      }

      *.disabled {
        color: ${config.palette.colors.foreground-disabled};
      }

      #backlight-slider,
      #pulseaudio-slider {
        min-height: 80px;
      }

      #backlight-slider slider,
      #pulseaudio-slider slider {
        background: transparent;
      }

      #backlight-slider trough,
      #pulseaudio-slider trough {
        min-width: 8px;
        background: ${config.palette.colors.background};
      }

      #backlight-slider highlight,
      #pulseaudio-slider highlight {
        background: ${config.palette.colors.info};
      }

      #backlight-slider,
      #pulseaudio-slider,
      #backlight-slider slider,
      #pulseaudio-slider slider,
      #backlight-slider trough,
      #pulseaudio-slider trough,
      #backlight-slider highlight,
      #pulseaudio-slider highlight {
        border: none;
        outline: none;
        box-shadow: none;
        outline-style: none;
      }

      #battery.low {
        color: ${config.palette.colors.warning};
      }

      #battery.critical {
        color: ${config.palette.colors.error};
      }

      #battery.charging,
      #battery.plugged {
        color: ${config.palette.colors.accent};
      }

      #language {
        padding-bottom: 4px;
      }

      #custom-stats {
        padding: 8px 0;
      }

      #idle_inhibitor.deactivated,
      #custom-do-not-disturb.deactivated {
        color: ${config.palette.colors.foreground-disabled};
      }

      /* Custom modules left-align their label; nudge it to the center. */
      #custom-privacy,
      #custom-do-not-disturb {
        padding-left: 10px;
      }

      #custom-privacy {
        color: ${config.palette.colors.error};
      }

      .modules-left,
      .modules-center,
      .modules-right {
        background-color: ${config.palette.colors.background};
        border: 1px solid ${colors.border};
        border-radius: 8px;
        padding: 12px 3px;
      }

      #pulseaudio.output.muted {
        color: ${config.palette.colors.foreground-disabled};
      }

      #pulseaudio.input.source-muted {
        color: ${config.palette.colors.foreground-disabled};
      }

      tooltip {
        background: transparent;
        border: none;
      }

      tooltip > box {
        background: ${config.palette.colors.surface};
        border: 1px solid ${config.palette.colors.border};
        border-radius: 8px;
        padding: 8px 12px;
        margin-left: 24px;
      }

      tooltip label {
        background: transparent;
        color: ${config.palette.colors.foreground};
      }

      window#waybar {
        background: transparent;
      }

      #workspaces button {
        background: none;
        box-shadow: none;
        border: none;
      }

      /* Workspace glyphs render slightly left of center; nudge them right. */
      #workspaces button label {
        padding-left: 2px;
      }
    '';
  };
}
