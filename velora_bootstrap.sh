#!/usr/bin/env bash
set -euo pipefail

# Защита от запуска от root / через sudo.
if [ "$EUID" -eq 0 ]; then
  echo "Ошибка: запускайте скрипт от обычного пользователя, не от root и не через sudo."
  echo "Скрипт сам поднимает права через sudo там, где это нужно."
  exit 1
fi

VELORA_DIR="$HOME/.config/hypr/velora"
STAMP="$(date +%Y%m%d-%H%M%S)"

# Удаляет временные каталоги при любом выходе, включая ошибки.
TMP_DIRS=()

cleanup_tmp() {
  local dir
  for dir in "${TMP_DIRS[@]}"; do
    if [ -n "$dir" ]; then
      rm -rf -- "$dir"
    fi
  done
}
trap cleanup_tmp EXIT

# Проверка, что репозиторий развёрнут в ~/.config/hypr/ до запуска.
for dir in fish starship hypridle folio hypr kitty quickshell themes appearance system-watchers; do
  if [ ! -d "$VELORA_DIR/$dir" ]; then
    echo "Ошибка: нет $VELORA_DIR/$dir"
    echo "Разверните репозиторий в ~/.config/hypr/ до запуска bootstrap."
    exit 1
  fi
done

# link_safe <цель> <ссылка> — создаёт симлинк.
# Существующий обычный файл или папка переносится в <ссылка>.bak.<дата>.
# Старый симлинк заменяется без бэкапа: он хранит только путь.
link_safe() {
  local target="$1"
  local link="$2"

  if [ -L "$link" ]; then
    rm -f "$link"
  elif [ -e "$link" ]; then
    mv "$link" "$link.bak.$STAMP"
    echo "  [бэкап] $link -> $link.bak.$STAMP"
  fi
  mkdir -p "$(dirname "$link")"
  ln -s "$target" "$link"
}

# ============================================================
# Определение железа по модулям.
# Возвращают 0 (есть) или 1 (нет), либо печатают результат.
# ============================================================

# Батарея. /sys/class/power_supply/BAT* экспортируется ядром для батарей
# ноутбука и ИБП. На десктопе без ИБП каталога нет.
has_battery() {
  compgen -G '/sys/class/power_supply/BAT*' > /dev/null
}

# Подсветка экрана. /sys/class/backlight/* — управляемая яркость
# встроенной панели. Только при встроенном дисплее (ноутбук).
has_backlight() {
  compgen -G '/sys/class/backlight/*' > /dev/null
}

# Bluetooth-адаптер. /sys/class/bluetooth/hci* — контроллер, видимый
# ядру. Отсутствует на десктопе без USB-свистка (или если свисток вынут).
has_bluetooth() {
  compgen -G '/sys/class/bluetooth/hci*' > /dev/null
}

# Производители GPU в системе. Читаем vendor ID каждой карты DRM
# из /sys/class/drm/cardN/device/vendor. Печатаем уникальные имена
# через пробел: nvidia, amd, intel.
detect_gpus() {
  local card vendor_id
  local -a vendors=()
  for card in /sys/class/drm/card*/; do
    # Отбираем только карты (card0), пропускаем коннекторы (card0-DP-1).
    [[ "$(basename "$card")" =~ ^card[0-9]+$ ]] || continue
    if [ -r "${card}device/vendor" ]; then
      vendor_id=$(cat "${card}device/vendor" 2>/dev/null)
      vendor_id=${vendor_id#0x}
      case "$vendor_id" in
        10de) vendors+=("nvidia") ;;
        1002) vendors+=("amd") ;;
        8086) vendors+=("intel") ;;
      esac
    fi
  done
  if [ ${#vendors[@]} -eq 0 ]; then
    return 1
  fi
  printf '%s\n' "${vendors[@]}" | sort -u | paste -sd' ' -
}

# === 1. Обновление системы ===
sudo pacman -Syu --noconfirm

# === 2. Пакеты из официальных репозиториев ===
PACMAN_PKGS=(
  # Hyprland + инфраструктура
  hyprland hyprlock hyprshot hypridle polkit hyprpolkitagent
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
  xorg-xwayland
  qt5-wayland qt6-wayland qt5ct qt6ct
  lua
  awww

  # Шрифты
  # ttf-jetbrains-mono — текст и код; значки Nerd идут отдельным шрифтом
  # ttf-nerd-fonts-symbols, он подключается правилом fontconfig.
  noto-fonts noto-fonts-cjk noto-fonts-emoji
  ttf-jetbrains-mono ttf-nerd-fonts-symbols ttf-nerd-fonts-symbols-common
  ttf-liberation ttf-dejavu adwaita-fonts gsfonts xorg-fonts-misc

  # Аудио
  pipewire pipewire-pulse pipewire-jack wireplumber pavucontrol playerctl
  opus alsa-lib

  # Shell
  fish starship lsd

  # CLI-утилиты
  less fastfetch btop wl-clipboard curl jq

  # Desktop-интеграция: MIME, меню приложений, кэш иконок
  desktop-file-utils xdg-utils gtk-update-icon-cache
  # Выбор терминала для GIO-приложений с Terminal=true (kitty в списке GLib нет)
  xdg-terminal-exec

  # Панель и лаунчер
  quickshell

  # Ночной режим: фильтр синего света
  hyprsunset

  # GUI-приложения
  firefox telegram-desktop obsidian

  # Файловый менеджер
  file-roller papers
  qt6-multimedia gvfs xdg-user-dirs

  # Автомонтирование
  udiskie

  # Темизация
  papirus-icon-theme adw-gtk-theme

  # Сеть
  nm-connection-editor networkmanager-openvpn

  # Системные звуки
  sound-theme-freedesktop

  # Уведомления
  libnotify

  # Запись дисков
  impression

  # Прочее
  qbittorrent
)

sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"

# === 2а. Folio: пакет из последнего release форка Velora ===
# Ассет в каждом релизе называется одинаково, поэтому адрес постоянный.
# Установщик тег не читает: версия видна в pacman -Q.
FOLIO_URL="https://github.com/MrTrigraf/folio/releases/latest/download"
FOLIO_ASSET="folio-velora-x86_64.pkg.tar.zst"

FOLIO_TMP="$(mktemp -d)"
TMP_DIRS+=("$FOLIO_TMP")
echo "[folio] скачивание $FOLIO_ASSET"
curl -fL -o "$FOLIO_TMP/$FOLIO_ASSET" "$FOLIO_URL/$FOLIO_ASSET"
curl -fL -o "$FOLIO_TMP/SHA256SUMS" "$FOLIO_URL/SHA256SUMS"
(cd "$FOLIO_TMP" && sha256sum -c SHA256SUMS)

# Файлы старой установки из исходников не принадлежат пакету, и обычный
# pacman -U отказал бы с конфликтом. --overwrite заменяет их на месте:
# отдельного шага «удалить всё до установки» нет.
echo "[folio] установка $FOLIO_ASSET"
sudo pacman -U --noconfirm \
  --overwrite '/usr/bin/folio' \
  --overwrite '/usr/share/applications/folio*.desktop' \
  --overwrite '/usr/share/xdg-desktop-portal/portals/folio.portal' \
  --overwrite '/usr/share/icons/hicolor/scalable/apps/folio.svg' \
  --overwrite '/usr/share/dbus-1/services/*folio*' \
  --overwrite '/usr/share/folio/*' \
  --overwrite '/usr/share/doc/folio/*' \
  --overwrite '/usr/share/licenses/folio/*' \
  "$FOLIO_TMP/$FOLIO_ASSET"
rm -rf -- "$FOLIO_TMP"
echo "[folio] установлен"

# Folio становится обработчиком каталогов.
xdg-mime default folio.desktop inode/directory 2>/dev/null || true

# === 2б. Omatunes: пакет из последнего release форка Velora ===
# Ассет в каждом релизе называется одинаково, адрес постоянный.
# Установщик тег не читает: версия видна в pacman -Q.
OMATUNES_URL="https://github.com/MrTrigraf/omatunes/releases/latest/download"
OMATUNES_ASSET="omatunes-velora-x86_64.pkg.tar.zst"

OMATUNES_TMP="$(mktemp -d)"
TMP_DIRS+=("$OMATUNES_TMP")
echo "[omatunes] скачивание $OMATUNES_ASSET"
curl -fL -o "$OMATUNES_TMP/$OMATUNES_ASSET" "$OMATUNES_URL/$OMATUNES_ASSET"
curl -fL -o "$OMATUNES_TMP/SHA256SUMS" "$OMATUNES_URL/SHA256SUMS"
(cd "$OMATUNES_TMP" && sha256sum -c SHA256SUMS)

# Старая установка в /opt с симлинками в /usr/local: её файлы не
# принадлежат пакету, а симлинк /usr/local/bin/omatunes перекрыл бы
# бинарник из /usr/bin. Пользовательские данные в ~/.config/omatunes
# не трогаем.
sudo rm -f \
  /usr/local/bin/omatunes \
  /usr/local/bin/omatunes-open \
  /usr/local/bin/omatunes-uninstall \
  /usr/local/share/applications/omatunes.desktop \
  /usr/local/share/icons/hicolor/256x256/apps/omatunes.png
sudo rm -rf /opt/omatunes

echo "[omatunes] установка $OMATUNES_ASSET"
sudo pacman -U --noconfirm "$OMATUNES_TMP/$OMATUNES_ASSET"
rm -rf -- "$OMATUNES_TMP"

# После удаления desktop-файла из /usr/local чистим его кеш, иначе файловый
# менеджер видит запись, которой больше нет.
sudo update-desktop-database /usr/local/share/applications 2>/dev/null || true
sudo gtk-update-icon-cache -q -t -f /usr/local/share/icons/hicolor 2>/dev/null || true

# Omatunes становится обработчиком аудиофайлов.
for mime in audio/mpeg audio/flac audio/ogg audio/opus audio/x-wav audio/wav \
            audio/mp4 audio/x-m4a audio/aac audio/x-aiff audio/aiff; do
  xdg-mime default omatunes.desktop "$mime" 2>/dev/null || true
done

echo "[omatunes] установлен"

# === 2в. Omaview: пакет из последнего release форка Velora ===
# Ассет в каждом релизе называется одинаково, адрес постоянный.
OMAVIEW_URL="https://github.com/MrTrigraf/omaview/releases/latest/download"
OMAVIEW_ASSET="omaview-velora-x86_64.pkg.tar.zst"

OMAVIEW_TMP="$(mktemp -d)"
TMP_DIRS+=("$OMAVIEW_TMP")
echo "[omaview] скачивание $OMAVIEW_ASSET"
curl -fL -o "$OMAVIEW_TMP/$OMAVIEW_ASSET" "$OMAVIEW_URL/$OMAVIEW_ASSET"
curl -fL -o "$OMAVIEW_TMP/SHA256SUMS" "$OMAVIEW_URL/SHA256SUMS"
(cd "$OMAVIEW_TMP" && sha256sum -c SHA256SUMS)

echo "[omaview] установка $OMAVIEW_ASSET"
sudo pacman -U --noconfirm "$OMAVIEW_TMP/$OMAVIEW_ASSET"
rm -rf -- "$OMAVIEW_TMP"

# Картинки и видео открывает Omaview; музыка остаётся за Omatunes.
for mime in image/jpeg image/png image/gif image/webp image/bmp image/tiff \
            image/svg+xml image/x-icon image/x-tga image/x-portable-pixmap image/x-portable-graymap \
            image/x-portable-bitmap image/x-xbitmap image/x-xpixmap image/heif image/heic image/avif image/jxl \
            video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo \
            video/mpeg video/ogg video/x-flv video/x-ms-wmv video/3gpp video/3gpp2 \
            video/x-ms-asf video/x-ogm+ogg video/x-theora+ogg video/mp2t video/x-m4v; do
  xdg-mime default omaview.desktop "$mime" 2>/dev/null || true
done

echo "[omaview] установлен"

# === 2г. Mnemora: пакет из последнего release ===
# Ассет в каждом релизе называется одинаково, адрес постоянный.
# Установщик тег не читает: версия видна в pacman -Q.
MNEMORA_URL="https://github.com/MrTrigraf/mnemora/releases/latest/download"
MNEMORA_ASSET="mnemora-x86_64.pkg.tar.zst"

MNEMORA_TMP="$(mktemp -d)"
TMP_DIRS+=("$MNEMORA_TMP")
echo "[mnemora] скачивание $MNEMORA_ASSET"
curl -fL -o "$MNEMORA_TMP/$MNEMORA_ASSET" "$MNEMORA_URL/$MNEMORA_ASSET"
curl -fL -o "$MNEMORA_TMP/SHA256SUMS" "$MNEMORA_URL/SHA256SUMS"
(cd "$MNEMORA_TMP" && sha256sum -c SHA256SUMS)

echo "[mnemora] установка $MNEMORA_ASSET"
sudo pacman -U --noconfirm "$MNEMORA_TMP/$MNEMORA_ASSET"
rm -rf -- "$MNEMORA_TMP"
echo "[mnemora] установлен"

# Markdown-файлы открываются в Mnemora; папки остаются за Folio.
xdg-mime default mnemora.desktop text/markdown text/x-markdown 2>/dev/null || true

# === 2д. Пакеты по модулям железа ===
# Батарея → upower (данные о заряде для Quickshell) и power-profiles-daemon
# (управление CPU-профилями через ACPI).
if has_battery; then
  echo "[detect] батарея обнаружена — ставлю upower power-profiles-daemon"
  sudo pacman -S --needed --noconfirm upower power-profiles-daemon
else
  echo "[detect] батареи нет — пропускаю upower power-profiles-daemon"
fi

# Подсветка → brightnessctl (управление яркостью встроенной панели).
if has_backlight; then
  echo "[detect] подсветка обнаружена — ставлю brightnessctl"
  sudo pacman -S --needed --noconfirm brightnessctl
else
  echo "[detect] подсветки нет — пропускаю brightnessctl"
fi

# Внешние мониторы → ddcutil и i2c-tools: яркость по DDC/CI.
# Ставятся всегда.
# Пакеты дают правило udev, автозагрузку i2c-dev и группу i2c.
echo "[deps] ставлю ddcutil i2c-tools"
sudo pacman -S --needed --noconfirm ddcutil i2c-tools
if ! getent group i2c > /dev/null; then
  echo "[deps] создаю группу i2c"
  sudo groupadd --system i2c
fi
if ! id -nG "$USER" | tr ' ' '\n' | grep -qx i2c; then
  echo "[deps] добавляю $USER в группу i2c (нужен повторный вход)"
  sudo usermod -aG i2c "$USER"
fi
# Модуль нужен сразу: без него /dev/i2c-* не появится до перезагрузки.
sudo modprobe i2c-dev

# Bluetooth → bluez + blueman (стек и GUI-менеджер).
if has_bluetooth; then
  echo "[detect] Bluetooth модуль обнаружена — ставлю bluez bluez-utils blueman"
  sudo pacman -S --needed --noconfirm bluez bluez-utils blueman
else
  echo "[detect] Bluetooth нет — пропускаю BT-стек"
fi

# === 3. Установка yay (AUR-хелпер) ===
if ! command -v yay &>/dev/null; then
  TMPDIR_YAY=$(mktemp -d)
  TMP_DIRS+=("$TMPDIR_YAY")
  git clone https://aur.archlinux.org/yay-bin.git "$TMPDIR_YAY/yay-bin"
  (cd "$TMPDIR_YAY/yay-bin" && makepkg -si --noconfirm)
  rm -rf "$TMPDIR_YAY"
fi

# === 4. Пакеты из AUR ===
AUR_PKGS=(
  vesktop-bin
  ttf-material-symbols-variable-git
  xcursor-pro-hyprcursor
  papirus-folders-git
)

yay -S --needed --noconfirm "${AUR_PKGS[@]}"

# === 5. Включение сервисов ===
# PipeWire — всегда (аудио-стек, user-сервисы).
systemctl --user enable --now pipewire pipewire-pulse wireplumber

# upower и power-profiles-daemon — только при батарее (system-сервисы).
if has_battery; then
  echo "[svc] Включаю upower.service power-profiles-daemon.service"
  sudo systemctl enable --now upower.service power-profiles-daemon.service
else
  echo "[svc] Пропускаю upower power-profiles-daemon"
fi

# bluetooth — только при BT-адаптере (system-сервис).
# Адаптер выключается при загрузке: AutoEnable=false. Включение — из Control Center.
if has_bluetooth; then
  echo "[svc] Включаю bluetooth.service"
  sudo systemctl enable --now bluetooth.service
  if [ -f /etc/bluetooth/main.conf ]; then
    sudo sed -i 's/^#\?AutoEnable=.*/AutoEnable=false/' /etc/bluetooth/main.conf
    sudo systemctl restart bluetooth.service
  fi
else
  echo "[svc] Пропускаю bluetooth.service"
fi

# === 6. Системные правки hyprlock (PAM + faillock) ===
# Arch-пакет hyprlock ставит неполный /etc/pam.d/hyprlock: только строка auth.
# Из-за этого не работает pam_faillock и возможен краш при разблокировке
# через pam_end (hyprwm/hyprlock#953). Дополняем до полного стека.
fix_hyprlock_pam() {
  local pam_file="/etc/pam.d/hyprlock"

  if [ ! -f "$pam_file" ]; then
    echo "  [pam] $pam_file не найден, пропускаю (hyprlock не установлен?)"
    return 0
  fi

  if grep -qE '^[[:space:]]*account[[:space:]]' "$pam_file" \
     && grep -qE '^[[:space:]]*session[[:space:]]' "$pam_file"; then
    echo "  [pam] account/session уже на месте, пропускаю"
    return 0
  fi

  echo "  [pam] дополняю $pam_file"
  sudo cp "$pam_file" "$pam_file.bak.$STAMP"
  sudo tee "$pam_file" > /dev/null <<'PAMEOF'
#%PAM-1.0
auth      include   login
account   include   login
session   include   login
PAMEOF
  echo "  [pam] готово"
}

# Снять лимит неудачных попыток PAM (deny = 0).
# ВНИМАНИЕ: /etc/security/faillock.conf глобален — отключает счётчик
# для ВСЕХ PAM-сервисов (TTY, sudo, hyprlock), не только для hyprlock.
# Осознанный выбор для домашней однопользовательской машины.
ensure_faillock_deny0() {
  local f="/etc/security/faillock.conf"

  if [ ! -f "$f" ]; then
    echo "  [faillock] $f не найден, пропускаю"
    return 0
  fi

  if grep -qE '^[[:space:]]*deny[[:space:]]*=[[:space:]]*0[[:space:]]*$' "$f"; then
    echo "  [faillock] deny = 0 уже установлен"
    return 0
  fi

  sudo cp "$f" "$f.bak.$STAMP"

  if grep -qE '^[[:space:]]*#?[[:space:]]*deny[[:space:]]*=' "$f"; then
    sudo sed -i -E 's/^[[:space:]]*#?[[:space:]]*deny[[:space:]]*=.*/deny = 0/' "$f"
  else
    echo 'deny = 0' | sudo tee -a "$f" > /dev/null
  fi
  echo "  [faillock] установлен deny = 0"
}

echo "=== Системные правки hyprlock ==="
fix_hyprlock_pam
ensure_faillock_deny0

# === 7. Смена оболочки на fish ===
# chsh от обычного пользователя требует пароль через PAM — в неинтерактивном
# скрипте это повесит выполнение. От root chsh меняет оболочку без запроса.
sudo chsh -s /usr/bin/fish "$USER"

# === 8. Генерация производных файлов темы ===
# Нужна до симлинков: GTK и Qt ссылаются на сгенерированные файлы.
# Команда theme set откатывает изменения при сбое генератора.
THEME_SCRIPT="$VELORA_DIR/appearance/theme.fish"
DEFAULT_THEME="kanagawa-paper"

fish "$THEME_SCRIPT" set "$DEFAULT_THEME"

# === 9. Симлинки fish, starship, hypridle ===
# Проверка до замены: пустой или битый fish-конфиг не должен занять место.
if [ ! -f "$VELORA_DIR/fish/config.fish" ]; then
  echo "Ошибка: нет $VELORA_DIR/fish/config.fish, пропускаю замену ~/.config/fish"
  exit 1
fi

# Симлинк создаётся ДО первого запуска fish: иначе fish создаст свою папку
# и симлинк ляжет рекурсивно.
link_safe "$VELORA_DIR/fish" ~/.config/fish
link_safe "$VELORA_DIR/starship/starship.toml" ~/.config/starship.toml
link_safe "velora/hypridle/hypridle.conf" ~/.config/hypr/hypridle.conf

# === 9c. Симлинк btop ===
# btop ищет темы в "$HOME/.config/btop/themes", поэтому симлинкуется папка
# целиком: btop дописывает свои настройки в btop.conf при выходе.
link_safe "$VELORA_DIR/btop" ~/.config/btop

# === 10. Симлинки темизации + цвет папок Papirus ===
# Симлинкуем КАЖДЫЙ файл отдельно: в ~/.config/gtk-3.0/ может лежать
# чужой bookmarks, а симлинк папки на папку даёт грабли colors/colors/.
THEMING_DIR="$VELORA_DIR/appearance"

link_safe "$THEMING_DIR/gtk/gtk-3.0/gtk.css"      ~/.config/gtk-3.0/gtk.css
link_safe "$THEMING_DIR/gtk/gtk-3.0/settings.ini" ~/.config/gtk-3.0/settings.ini
link_safe "$THEMING_DIR/gtk/gtk-4.0/gtk.css"      ~/.config/gtk-4.0/gtk.css
link_safe "$THEMING_DIR/gtk/gtk-4.0/settings.ini" ~/.config/gtk-4.0/settings.ini

link_safe "$THEMING_DIR/cursor/default" ~/.icons/default

link_safe "$THEMING_DIR/qt/qt5ct/qt5ct.conf"             ~/.config/qt5ct/qt5ct.conf
link_safe "$THEMING_DIR/qt/qt5ct/colors/velora.conf"     ~/.config/qt5ct/colors/velora.conf
link_safe "$THEMING_DIR/qt/qt6ct/qt6ct.conf"             ~/.config/qt6ct/qt6ct.conf
link_safe "$THEMING_DIR/qt/qt6ct/colors/velora.conf"     ~/.config/qt6ct/colors/velora.conf

# === 10а. Folio, Omatunes и Omaview: цветовая тема ===
# Все три читают ~/.local/state/omarchy/current/theme/colors.toml.
# Папка theme — симлинк на velora/folio/theme; colors.toml пишет theme set.
# theme.name нужен Omatunes для live-переключения темы.
# Omaview берёт тот же путь по умолчанию, отдельной привязки ему не нужно.
FOLIO_THEME_DIR="$VELORA_DIR/folio/theme"
link_safe "$FOLIO_THEME_DIR" ~/.local/state/omarchy/current/theme
link_safe "$VELORA_DIR/folio/theme.name" ~/.local/state/omarchy/current/theme.name

# === 10б. Mnemora: тема ===
# Файл theme.json пишет appearance/generators/mnemora.fish.
# Наружу идёт симлинк; settings.json пользователя не трогаем.
link_safe "$VELORA_DIR/mnemora/theme.json" ~/.config/mnemora/theme.json

# === 10в. Симлинк fontconfig ===
# Исходный конфиг, не производный файл темы: задаёт sans-serif, serif,
# monospace, CJK-правила и подстановку Symbols Nerd Font для значков.
link_safe "$THEMING_DIR/fontconfig/fonts.conf" ~/.config/fontconfig/fonts.conf

# Кэш шрифтов пересобирается после установки пакетов и нового конфига.
fc-cache -f
echo "  [fonts] кэш fontconfig пересобран"

if command -v papirus-folders &>/dev/null; then
  echo "  [papirus] устанавливаю цвет папок: paleorange"
  sudo papirus-folders -C paleorange --theme Papirus-Dark
else
  echo "  [papirus] утилита не найдена, пропускаю смену цвета"
fi

# === 11. System-watchers (упавшие systemd-юниты) ===
# Симлинкуем service+timer в ~/.config/systemd/user (обязательный путь,
# переопределить нельзя), перезагружаем systemd и активируем таймер.
# Таймер раз в 5 минут собирает `systemctl --failed` (system + user scope).
# При появлении новых упавших юнитов шлёт notify-send с urgency=critical.
SYSWATCH_DIR="$VELORA_DIR/system-watchers"

# Скрипт должен быть исполняемым (на случай, если git не сохранил +x).
chmod +x "$SYSWATCH_DIR/failed-units-check.fish"

link_safe "$SYSWATCH_DIR/failed-units-check.service" ~/.config/systemd/user/failed-units-check.service
link_safe "$SYSWATCH_DIR/failed-units-check.timer"   ~/.config/systemd/user/failed-units-check.timer

systemctl --user daemon-reload
systemctl --user enable --now failed-units-check.timer
echo "  [system-watchers] failed-units-check.timer активирован"

# === 11б. gamemode ===
# gamemode читает конфиг только из ~/.config/gamemode.ini.
# Файл лежит в репозитории, наружу идёт симлинк.
GAMEMODE_DIR="$VELORA_DIR/gamemode"

chmod +x "$GAMEMODE_DIR/game-mode.fish"
link_safe "$GAMEMODE_DIR/gamemode.ini" ~/.config/gamemode.ini
echo "  [gamemode] game-mode.fish и gamemode.ini подключены"

# === 12. Точка входа Hyprland ===
# Не переключается автоматически: сначала проверка velora/hypr вручную.
# Команда для ручного переключения (см. отчёт этапа 1):
#   Hyprland --verify-config --config ~/.config/hypr/velora/hypr/hyprland.lua
echo "=== Готово. Точка входа ~/.config/hypr/hyprland.lua не изменена. ==="
