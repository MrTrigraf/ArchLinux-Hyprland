-- hyprctl clients     - узнать class всех окон
-- hyprctl activewindow - узнать о текущем активном окне

-- ============================================================================
-- WORKSPACES
-- ============================================================================

-- Persistent workspaces и привязка к мониторам.
-- 1..5 — первый монитор, 6..10 — второй. Это стартовая привязка:
-- выбранный в Display главный монитор применяет
-- services/system/WorkspaceMonitors.qml.
-- hl.get_monitors() при отсутствии композитора возвращает пустой список,
-- поэтому вызов защищён pcall: verify-config не должен падать.
local function apply_workspace_monitors()
  local ok, monitors = pcall(hl.get_monitors)
  if not ok or type(monitors) ~= "table" or #monitors == 0 then
    return
  end

  local main = monitors[1]
  local second = monitors[2]

  for i = 1, 10 do
    local monitor = (i <= 5) and main or second
    if monitor and monitor.name then
      hl.workspace_rule({
        workspace  = tostring(i),
        persistent = true,
        monitor    = monitor.name,
      })
    elseif i <= 5 then
      -- Один монитор: первые пять остаются на нём
      hl.workspace_rule({
        workspace  = tostring(i),
        persistent = true,
      })
    end
  end
end

apply_workspace_monitors()

-- Монитор может быть подключён позже загрузки конфига.
-- В этот момент первых правил для 6..10 ещё нет: hl.get_monitors()
-- возвращает только eDP. Пересобираем привязку при hotplug.
hl.on("hyprland.start", apply_workspace_monitors)
hl.on("monitor.added", apply_workspace_monitors)
hl.on("monitor.removed", apply_workspace_monitors)
hl.on("monitor.layout_changed", apply_workspace_monitors)

-- ============================================================================
-- GLOBAL RULES
-- ============================================================================

hl.window_rule({
  name           = "suppress-maximize-events",
  match          = { class = ".*" },
  suppress_event = "maximize",
})

hl.window_rule({
  name  = "fix-xwayland-drags",
  match = {
    class      = "^$",
    title      = "^$",
    xwayland   = true,
    float      = true,
    fullscreen = false,
    pin        = false,
  },
  no_focus = true,
})

hl.window_rule({
  name  = "move-hyprland-run",
  match = { class = "hyprland-run" },
  move  = "20 monitor_h-120",
  float = true,
})

-- ============================================================================
-- PER-APPLICATION RULES
-- ============================================================================

---- blueman-manager ----
hl.window_rule({
  name   = "blueman-manager",
  match  = { class = "^(blueman-manager)$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

---- cmus ----
hl.window_rule({
  name   = "cmus-floating",
  match  = { class = "^(cmus-floating)$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

---- file-roller ----
hl.window_rule({
  name   = "file-roller",
  match  = { class = "^(org.gnome.FileRoller)$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

---- firefox ----
-- PiP (Picture-in-Picture): малое окно, прижатое к правому нижнему углу,
-- видимое на всех воркспейсах.
hl.window_rule({
  name  = "firefox-pip",
  match = { class = "^(firefox)$", title = "Картинка в картинке|Picture-in-Picture" },
  float = true,
  size  = { "(monitor_w*0.3)", "(monitor_h*0.25)" },
  move  = { "monitor_w-window_w-25", "monitor_h-window_h-55" },
  pin   = true,
})

---- hyprpolkitagent ----
hl.window_rule({
  name   = "hyprpolkitagent",
  match  = { class = "^(hyprpolkitagent)$" },
  float  = true,
  size   = { "(monitor_w*0.4)", "(monitor_h*0.3)" },
  center = true,
})

---- impression ----
hl.window_rule({
  name   = "impression",
  match  = { class = "^(io.gitlab.adhami3310.Impression)$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

---- kitty ----
-- floating-kitty: специальный класс для floating-терминалов из бара/скриптов.
-- Запуск: kitty --class floating-kitty ...
hl.window_rule({
  name   = "bar-floating-kitty",
  match  = { class = "^floating-kitty$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

---- nautilus ----
-- Основное окно файлового менеджера.
hl.window_rule({
  name   = "nautilus",
  match  = { class = "^(org.gnome.Nautilus|nautilus)$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

-- Sushi: preview-окно nautilus (вызывается пробелом на файле).
hl.window_rule({
  name   = "sushi-preview",
  match  = { class = "^(org.gnome.NautilusPreviewer)$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

---- nm-connection-editor ----
hl.window_rule({
  name   = "nm-connection-editor",
  match  = { class = "^(nm-connection-editor)$" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

---- showtime ----
hl.window_rule({
  name  = "showtime",
  match = { class = "^(org.gnome.Showtime)$" },
  float = true,
  size  = { "(monitor_w*0.75)", "(monitor_h*0.8)" },
})

---- steam ----
-- Главное окно Steam (библиотека). Плавающее, по центру, как остальные app-окна.
hl.window_rule({
  name   = "steam-main",
  match  = { class = "^(steam)$", title = "^(Steam)$" },
  float  = true,
  size   = { "(monitor_w*0.7)", "(monitor_h*0.8)" },
  center = true,
})

-- Список друзей — небольшое плавающее окно.
hl.window_rule({
  name   = "steam-friends",
  match  = { class = "^(steam)$", title = "(Список друзей)" },
  float  = true,
  size   = { "(monitor_w*0.25)", "(monitor_h*0.6)" },
  center = true,
})

-- Настройки
hl.window_rule({
  name   = "steam-windows",
  match  = { class = "^(steam)$", title = "(Настройки)" },
  float  = true,
  size   = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
  center = true,
})

-- Отключить анимации открытия/закрытия для всех окон Steam.
hl.window_rule({
  name    = "steam-no-anim",
  match   = { class = "^(steam)$" },
  no_anim = true,
})

---- viewnior ----
hl.window_rule({
  name  = "viewnior",
  match = { class = "^(viewnior)$" },
  float = true,
  size  = { "(monitor_w*0.6)", "(monitor_h*0.65)" },
})
