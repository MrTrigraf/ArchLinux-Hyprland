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

# gamemoded запускается как systemd-сервис и не наследует переменные
# Hyprland. Без них hyprctl и qs ipc из хука не работают.
# Берём первый запущенный экземпляр Hyprland.
if not set -q HYPRLAND_INSTANCE_SIGNATURE
    set -l instances (hyprctl instances)
    set -l signatures (string match -r '^instance .+:$' $instances \
        | string replace -r '^instance (.+):$' '$1')
    if test -n "$signatures[1]"
        set -gx HYPRLAND_INSTANCE_SIGNATURE $signatures[1]
    end
end

if not set -q WAYLAND_DISPLAY
    set -l instances (hyprctl instances)
    set -l sockets (string match -r 'wl socket: .+$' $instances \
        | string replace -r '^.*wl socket: (.+)$' '$1')
    if test -n "$sockets[1]"
        set -gx WAYLAND_DISPLAY $sockets[1]
    end
end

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
