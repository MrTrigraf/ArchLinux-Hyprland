# ============================================================
# Генератор: quickshell/theme/Theme.qml
#
# Вызывается из _theme_generate (theme.fish) после разбора
# активной темы. Пишет velora/quickshell/theme/Theme.qml —
# файл не коммитится в git.
#
# В файл попадают только цвета и путь к обоям. Размеры,
# отступы и логика лежат в Style.qml и Metrics.qml.
#
# Мэппинг (свойство QML -> ключ theme.conf):
#   background          = background
#   foreground          = foreground
#   selectionBackground = selection_background (фолбэк: background)
#   selectionForeground = selection_foreground (фолбэк: foreground)
#   accent              = <accent> из метаданных (дефолт color4)
#   color0..color15     = color0..color15
# ============================================================

function _gen_quickshell
    set -l dir $VELORA_ROOT/quickshell/theme
    mkdir -p -- $dir
    or return 1

    set -l accent_key (_theme_meta accent)
    if test -z "$accent_key"
        set accent_key color4
    end

    set -l bg (_theme_color background)
    set -l fg (_theme_color foreground)
    set -l sel_bg (_theme_color selection_background)
    set -l sel_fg (_theme_color selection_foreground)
    if test -z "$sel_bg"
        set sel_bg $bg
    end
    if test -z "$sel_fg"
        set sel_fg $fg
    end
    set -l accent (_theme_color $accent_key)

    # Любой пустой цвет дал бы битый QML — прерываемся до записи
    for c in $bg $fg $sel_bg $sel_fg $accent
        if not string match -qr -- '^#[0-9a-fA-F]{6}$' "$c"
            echo "Ошибка [quickshell]: неверный цвет '$c'" >&2
            return 1
        end
    end

    set -l pal
    for i in (seq 0 15)
        set -l c (_theme_color color$i)
        if not string match -qr -- '^#[0-9a-fA-F]{6}$' "$c"
            echo "Ошибка [quickshell]: неверный цвет color$i '$c'" >&2
            return 1
        end
        set -a pal "    readonly property color color$i: \"$c\""
    end

    set -l theme_dir $THEME_ROOT/(_theme_meta name)
    set -l wall (_theme_meta wallpaper)
    set -l wall_path
    if test -n "$wall"
        set wall_path $theme_dir/wallpapers/$wall
    end

    set -l lines
    set -a lines '// Сгенерировано командой theme set. Править руками нельзя.'
    set -a lines '// Источник: velora/themes/current/theme.conf'
    set -a lines 'pragma Singleton'
    set -a lines ''
    set -a lines 'import QtQuick'
    set -a lines 'import Quickshell'
    set -a lines ''
    set -a lines 'Singleton {'
    set -a lines "    readonly property string themeName: \"$(_theme_meta name)\""
    set -a lines "    readonly property string variant: \"$(_theme_meta variant)\""
    set -a lines "    readonly property string wallpaperPath: \"$wall_path\""
    set -a lines ''
    set -a lines "    readonly property color background: \"$bg\""
    set -a lines "    readonly property color foreground: \"$fg\""
    set -a lines "    readonly property color selectionBackground: \"$sel_bg\""
    set -a lines "    readonly property color selectionForeground: \"$sel_fg\""
    set -a lines "    readonly property color accent: \"$accent\""
    set -a lines ''
    for l in $pal
        set -a lines $l
    end
    set -a lines '}'

    # Запись через временный файл, но БЕЗ mv: атомарная замена меняет inode
    # и ломает слежение Quickshell за Theme.qml. cp пишет в тот же inode,
    # watcher остаётся рабочим, цвета применяются без перезагрузки бара.
    set -l tmp $dir/Theme.qml.tmp.$fish_pid
    printf '%s\n' $lines >$tmp
    or begin
        echo "Ошибка [quickshell]: не удалось записать $tmp" >&2
        return 1
    end
    cp -- $tmp $dir/Theme.qml
    set -l rc $status
    rm -f -- $tmp
    if test $rc -ne 0
        echo "Ошибка [quickshell]: не удалось записать $dir/Theme.qml" >&2
        return 1
    end
    echo "  [quickshell] $dir/Theme.qml"
end
