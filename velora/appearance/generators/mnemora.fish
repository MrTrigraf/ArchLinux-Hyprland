# ============================================================
# Генератор: Mnemora
#
# Вызывается из _theme_generate (theme.fish) после разбора
# активной темы. Пишет velora/mnemora/theme.json.
# Файл не коммитится в git.
#
# Mnemora читает тему из ~/.config/mnemora/theme.json
# (симлинк на файл Velora, создаёт bootstrap).
# Схема theme.json версии 1 допускает частичную палитру:
# недостающие роли Mnemora выводит сама из background,
# foreground и accent. Здесь передаются также семантические
# цвета и selection, чтобы редактор совпадал с палитрой Velora.
# ============================================================

# _mnemora_is_light <#RRGGBB> — светлый ли фон. Порог — середина YIQ.
function _mnemora_is_light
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

function _gen_mnemora
    set -l dir $VELORA_ROOT/mnemora
    mkdir -p -- $dir
    or return 1

    set -l accent_key (_theme_meta accent)
    if test -z "$accent_key"
        set accent_key color4
    end

    set -l theme_name (_theme_meta name)
    if test -z "$theme_name"
        echo "Ошибка [mnemora]: нет метаданных 'name' темы" >&2
        return 1
    end

    set -l bg (_theme_color background)
    set -l fg (_theme_color foreground)
    set -l sel_bg (_theme_color selection_background)
    set -l sel_fg (_theme_color selection_foreground)
    set -l accent (_theme_color $accent_key)
    set -l c1 (_theme_color color1)
    set -l c2 (_theme_color color2)
    set -l c3 (_theme_color color3)
    set -l c4 (_theme_color color4)
    set -l c5 (_theme_color color5)
    set -l c6 (_theme_color color6)
    set -l c12 (_theme_color color12)
    set -l c16 (_theme_color color16)

    if test -z "$sel_bg"
        set sel_bg $bg
    end
    if test -z "$sel_fg"
        set sel_fg $fg
    end
    if test -z "$c12"
        set c12 $c4
    end
    if test -z "$c16"
        set c16 $c3
    end

    for c in $bg $fg $sel_bg $sel_fg $accent $c1 $c2 $c3 $c4 $c5 $c6 $c12 $c16
        if not string match -qr -- '^#[0-9a-fA-F]{6}$' "$c"
            echo "Ошибка [mnemora]: неверный цвет '$c'" >&2
            return 1
        end
    end

    set -l mode dark
    if _mnemora_is_light $bg
        set mode light
    end

    set -l lines
    set -a lines '{'
    set -a lines "  \"version\": 1,"
    set -a lines "  \"name\": \"$theme_name\","
    set -a lines "  \"mode\": \"$mode\","
    set -a lines '  "palette": {'
    set -a lines "    \"background\": \"$bg\","
    set -a lines "    \"foreground\": \"$fg\","
    set -a lines "    \"accent\": \"$accent\","
    set -a lines "    \"selection\": \"$sel_bg\","
    set -a lines "    \"selection_foreground\": \"$sel_fg\","
    set -a lines "    \"red\": \"$c1\","
    set -a lines "    \"yellow\": \"$c3\","
    set -a lines "    \"orange\": \"$c16\","
    set -a lines "    \"green\": \"$c2\","
    set -a lines "    \"cyan\": \"$c6\","
    set -a lines "    \"blue\": \"$c12\","
    set -a lines "    \"magenta\": \"$c5\""
    set -a lines '  }'
    set -a lines '}'

    # Запись через cp поверх файла сохраняет inode: Mnemora следит за
    # theme.json через QFileSystemWatcher и перечитывает тему без перезапуска.
    set -l target $dir/theme.json
    set -l tmp $target.new.$fish_pid
    printf '%s\n' $lines >$tmp
    or begin
        echo "Ошибка [mnemora]: не удалось записать $tmp" >&2
        return 1
    end
    cp -- $tmp $target
    set -l rc $status
    rm -f -- $tmp
    if test $rc -ne 0
        echo "Ошибка [mnemora]: не удалось записать $target" >&2
        return 1
    end
    echo "  [mnemora] $target"
end
