# ============================================================
# Генератор: Folio
#
# Вызывается из _theme_generate (theme.fish) после разбора
# активной темы. Пишет velora/folio/theme/colors.toml
# и velora/folio/theme.name.
# Файлы не коммитятся в git.
#
# Folio и Omatunes читают цвета из
# ~/.local/state/omarchy/current/theme/colors.toml.
# Bootstrap делает ~/.local/state/omarchy/current/theme
# симлинком на velora/folio/theme.
# theme.name Omatunes использует для live-переключения темы.
#
# Формат — Omarchy colors.toml: mode = "dark" | "light",
# затем accent, background, foreground и именованные цвета.
#
# Мэппинг (ключ Folio -> ключ theme.conf):
#   accent             = accent из метаданных (по умолчанию color4)
#   background         = background
#   foreground         = foreground
#   selection          = selection_background (фолбэк: background)
#   lighter_background = selection_background (тёмная тема)
#   dark_background    = background, смешанный с чёрным
#   red/yellow/...     = color1..color6
#   blue               = color12 (яркий синий: color4 бывает тёмным)
#   orange             = color16 (фолбэк: color3)
#   bright_*           = color9..color15
#
# Запись идёт через cp поверх существующего файла: Folio следит
# за inode colors.toml. Замена через mv ломает это слежение так же,
# как у Theme.qml в Quickshell.
# ============================================================

# _folio_mix <#RRGGBB> <#RRGGBB> <доля> — смешивает два цвета.
function _folio_mix
    set -l a (string replace -- '#' '' "$argv[1]")
    set -l b (string replace -- '#' '' "$argv[2]")
    set -l t $argv[3]

    for h in $a $b
        if not string match -qr -- '^[0-9a-fA-F]{6}$' "$h"
            echo "Ошибка [folio]: неверный цвет '#$h'" >&2
            return 1
        end
    end
    if not string match -qr -- '^(0(\.\d+)?|1(\.0+)?)$' "$t"
        echo "Ошибка [folio]: неверная доля смешивания '$t'" >&2
        return 1
    end

    set -l ar (math "0x"(string sub -s 1 -l 2 -- $a))
    set -l ag (math "0x"(string sub -s 3 -l 2 -- $a))
    set -l ab (math "0x"(string sub -s 5 -l 2 -- $a))
    set -l br (math "0x"(string sub -s 1 -l 2 -- $b))
    set -l bg (math "0x"(string sub -s 3 -l 2 -- $b))
    set -l bb (math "0x"(string sub -s 5 -l 2 -- $b))

    set -l r (math "round((1 - $t) * $ar + $t * $br)")
    set -l g (math "round((1 - $t) * $ag + $t * $bg)")
    set -l bl (math "round((1 - $t) * $ab + $t * $bb)")

    printf '#%02x%02x%02x\n' $r $g $bl
end

# _folio_is_light <#RRGGBB> — светлый ли фон. Порог — середина YIQ.
function _folio_is_light
    set -l hex (string replace -- '#' '' "$argv[1]")
    if not string match -qr -- '^[0-9a-fA-F]{6}$' "$hex"
        return 1
    end

    set -l r (math "0x"(string sub -s 1 -l 2 -- $hex))
    set -l g (math "0x"(string sub -s 3 -l 2 -- $hex))
    set -l b (math "0x"(string sub -s 5 -l 2 -- $hex))
    set -l y (math "0.299*$r + 0.587*$g + 0.114*$b")

    test $y -gt 128
end

# _folio_write <файл> <строки...> — запись с сохранением inode.
function _folio_write
    set -l target $argv[1]
    set -l tmp $target.new.$fish_pid

    printf '%s\n' $argv[2..-1] >$tmp
    or begin
        rm -f -- $tmp
        return 1
    end

    cp -- $tmp $target
    set -l rc $status
    rm -f -- $tmp
    return $rc
end

function _gen_folio
    set -l dir $VELORA_ROOT/folio/theme
    mkdir -p -- $dir
    or return 1

    set -l accent_key (_theme_meta accent)
    if test -z "$accent_key"
        set accent_key color4
    end

    set -l theme_name (_theme_meta name)
    if test -z "$theme_name"
        echo "Ошибка [folio]: нет метаданных 'name' темы" >&2
        return 1
    end

    set -l bg (_theme_color background)
    set -l fg (_theme_color foreground)
    set -l sel_bg (_theme_color selection_background)
    set -l accent (_theme_color $accent_key)
    set -l c1 (_theme_color color1)
    set -l c2 (_theme_color color2)
    set -l c3 (_theme_color color3)
    set -l c4 (_theme_color color4)
    set -l c5 (_theme_color color5)
    set -l c6 (_theme_color color6)
    set -l c9 (_theme_color color9)
    set -l c10 (_theme_color color10)
    set -l c11 (_theme_color color11)
    set -l c12 (_theme_color color12)
    set -l c13 (_theme_color color13)
    set -l c14 (_theme_color color14)
    set -l c15 (_theme_color color15)
    set -l c16 (_theme_color color16)

    if test -z "$sel_bg"
        set sel_bg $bg
    end
    if test -z "$c16"
        set c16 $c3
    end
    if test -z "$c4"
        set c4 $c12
    end

    for c in $bg $fg $sel_bg $accent $c1 $c2 $c3 $c4 $c5 $c6 $c9 $c10 $c11 $c12 $c13 $c14 $c15 $c16
        if not string match -qr -- '^#[0-9a-fA-F]{6}$' "$c"
            echo "Ошибка [folio]: неверный цвет '$c'" >&2
            return 1
        end
    end

    set -l mode dark
    set -l dark_bg
    set -l darker_bg
    set -l lighter_bg
    if _folio_is_light $bg
        set mode light
        set dark_bg (_folio_mix $bg '#000000' 0.06)
        set darker_bg (_folio_mix $bg '#000000' 0.12)
        set lighter_bg (_folio_mix $bg '#FFFFFF' 0.04)
    else
        set dark_bg (_folio_mix $bg '#000000' 0.18)
        set darker_bg (_folio_mix $bg '#000000' 0.32)
        if test "$sel_bg" != "$bg"
            set lighter_bg $sel_bg
        else
            set lighter_bg (_folio_mix $bg '#FFFFFF' 0.08)
        end
    end

    set -l selection (_folio_mix $bg $fg 0.12)
    if test "$sel_bg" != "$bg"
        set selection $sel_bg
    end
    set -l muted (_folio_mix $bg $fg 0.35)
    set -l dark_fg (_folio_mix $fg $bg 0.55)
    set -l light_fg (_folio_mix $fg $bg 0.25)
    set -l brown (_folio_mix $c16 $bg 0.55)
    set -l blue $c12
    if test -z "$blue"
        set blue $c4
    end

    set -l lines
    set -a lines '# colors.toml — сгенерирован командой theme set, править руками нельзя.'
    set -a lines '# Источник: velora/themes/current/theme.conf'
    set -a lines ''
    set -a lines "mode = \"$mode\""
    set -a lines ''
    set -a lines "accent = \"$accent\""
    set -a lines "selection = \"$selection\""
    set -a lines "muted = \"$muted\""
    set -a lines ''
    set -a lines "background = \"$bg\""
    set -a lines "dark_background = \"$dark_bg\""
    set -a lines "darker_background = \"$darker_bg\""
    set -a lines "lighter_background = \"$lighter_bg\""
    set -a lines ''
    set -a lines "foreground = \"$fg\""
    set -a lines "dark_foreground = \"$dark_fg\""
    set -a lines "light_foreground = \"$light_fg\""
    set -a lines "bright_foreground = \"$c15\""
    set -a lines ''
    set -a lines "red = \"$c1\""
    set -a lines "yellow = \"$c3\""
    set -a lines "orange = \"$c16\""
    set -a lines "green = \"$c2\""
    set -a lines "cyan = \"$c6\""
    set -a lines "blue = \"$blue\""
    set -a lines "magenta = \"$c5\""
    set -a lines "brown = \"$brown\""
    set -a lines ''
    set -a lines "bright_red = \"$c9\""
    set -a lines "bright_yellow = \"$c11\""
    set -a lines "bright_green = \"$c10\""
    set -a lines "bright_cyan = \"$c14\""
    set -a lines "bright_blue = \"$c12\""
    set -a lines "bright_magenta = \"$c13\""

    _folio_write $dir/colors.toml $lines
    or begin
        echo "Ошибка [folio]: не удалось записать $dir/colors.toml" >&2
        return 1
    end
    echo "  [folio] $dir/colors.toml"

    # Omatunes сравнивает theme.name при проверке смены темы.
    _folio_write $VELORA_ROOT/folio/theme.name $theme_name
    or begin
        echo "Ошибка [folio]: не удалось записать $VELORA_ROOT/folio/theme.name" >&2
        return 1
    end
    echo "  [folio] $VELORA_ROOT/folio/theme.name"
end
