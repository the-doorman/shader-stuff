{ ... }:

{
  home-manager.sharedModules = [
    (
      { config, ... }:
      let
        persistentWorkspaces = builtins.toJSON config.custom.persistentWorkspaces;
      in
      {
        programs.fish.enable = true;
        programs.fish.functions.hypr-ws-move = {
          body = ''
            set -l monitors (hyprctl monitors -j | string collect)
            set -l jq_defs 'def monitor_label: "\(.name): \(.description); \(.width)x\(.height)@\(.refreshRate | round)";'

            # Eingabe: Workspace-Liste, $mons: Monitor-Liste, $persistent: persistente Workspace-IDs
            # Ausgabe: "<id>. <monitor-label>" für alle vorhandenen und alle persistenten Workspaces.
            # Noch nicht angelegte Workspaces werden dem fokussierten Monitor zugeordnet.
            set -l ws_filter '
                ($mons | map({key: .name, value: .}) | from_entries)                                as $monitor_by_name
                | ($mons | map(select(.focused)) | first | .name)                                   as $focused
                | (map(select(.id > 0) | {key: (.id | tostring), value: .monitor}) | from_entries)  as $ws_monitor
                | (([.[].id | select(. > 0)] + $persistent) | unique[])                             as $id
                | $monitor_by_name[$ws_monitor[$id | tostring] // $focused]                         as $m
                | "\($id). \($m | monitor_label)"
            '

            # 1. Workspace wählen
            set -l ws_choice (
                hyprctl workspaces -j |
                jq -r --argjson mons "$monitors" --argjson persistent '${persistentWorkspaces}' "$jq_defs $ws_filter" |
                fuzzel --dmenu --prompt 'Workspace: '
            )
            test -n "$ws_choice"; or return

            # 2. Zielmonitor wählen
            set -l mon_choice (
                echo $monitors |
                jq -r "$jq_defs .[] | monitor_label" |
                fuzzel --dmenu --prompt 'Monitor: '
            )
            test -n "$mon_choice"; or return

            # Id bzw. Monitorname aus der gewählten Zeile extrahieren
            set -l ws  (string split -m1 -f1 . -- $ws_choice)
            set -l mon (string split -m1 -f1 : -- $mon_choice)

            hyprctl dispatch "hl.dsp.workspace.move({ workspace = \"$ws\", monitor = \"$mon\" })"
          '';
        };
      }
    )
  ];
}
