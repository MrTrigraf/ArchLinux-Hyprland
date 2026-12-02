#!/usr/bin/env fish
# open.fish — открыть путь в приложении по расширению.

set -l path $argv[1]

if test -z "$path"
    exit 1
end

# Папка открывается файловым менеджером
if test -d "$path"
    if command -q nautilus
        nautilus $path >/dev/null 2>&1 &
    end
    exit 0
end

set -l ext (string lower -- (path extension -- $path))
set ext (string replace -r -- '^\.' '' $ext)

switch $ext
    case go mod sum tmpl gohtml sh bash zsh fish html htm css scss sass less xml svg \
        md markdown rst txt org adoc json jsonc json5 yaml yml toml ini conf config env \
        properties desktop service timer target mount nix qml qss rasi lock \
        mk cmake ninja dockerfile containerfile csv tsv log \
        lua luau py rs js jsx ts tsx mjs cjs vue svelte astro \
        c h cpp cc cxx hpp rb php java kt swift zig nim ml ''
        kitty --detach -e nvim $path >/dev/null 2>&1 &
    case pdf
        if command -q evince
            evince $path >/dev/null 2>&1 &
        else
            xdg-open $path >/dev/null 2>&1 &
        end
    case png jpg jpeg webp gif bmp ico tiff avif
        if command -q viewnior
            viewnior $path >/dev/null 2>&1 &
        else
            xdg-open $path >/dev/null 2>&1 &
        end
    case mp3 flac ogg wav aac m4a opus wma alac ape wv dsf dff
        # Ждём готовности сокета cmus, иначе команда теряется
        if not cmus-remote -Q >/dev/null 2>&1
            kitty --detach --class cmus-floating -e cmus >/dev/null 2>&1 &
            for i in (seq 1 30)
                sleep 0.1
                if cmus-remote -Q >/dev/null 2>&1
                    break
                end
            end
        end
        cmus-remote -f $path >/dev/null 2>&1
    case mp4 avi mkv mov wmv flv webm m4v 3gp mpg mpeg ts vob ogv ogm rmvb qt
        if command -q showtime
            showtime $path >/dev/null 2>&1 &
        else
            xdg-open $path >/dev/null 2>&1 &
        end
    case '*'
        xdg-open $path >/dev/null 2>&1 &
end

exit 0
