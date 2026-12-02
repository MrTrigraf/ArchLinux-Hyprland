#!/usr/bin/env fish

# ════════════════════════════════════════════════════════════════════
#  game-mode.fish — вкл/выкл игрового режима.
#
#  on  — одним eval-вызовом гасит анимации, блюр, тени, скругления
#        и прозрачность Hyprland, затем сообщает Quickshell включить
#        игровой режим.
#  off — hyprctl reload возвращает конфиг Hyprland, затем Quickshell
#        выключает игровой режим и снова включает анимации.
# ════════════════════════════════════════════════════════════════════

set -l qs_path ~/.config/hypr/velora/quickshell

switch $argv[1]
    case on
        hyprctl eval 'hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false }, rounding = 0, active_opacity = 1.0, inactive_opacity = 1.0 } })'
        qs ipc -p $qs_path call gamemode on; or true
    case off
        hyprctl reload
        qs ipc -p $qs_path call gamemode off; or true
    case '*'
        echo "usage: game-mode.fish [on|off]"
        exit 1
end
