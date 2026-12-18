---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us,ru",
        kb_variant = "",
        kb_model   = "",
        kb_options = "grp:alt_shift_toggle",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "folio"
local browser     = "firefox"
local ide         = "nvim"
local notes       = "mnemora"

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

---- program ----
hl.bind(mainMod .. " + RETURN",     hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + N",          hl.dsp.exec_cmd(terminal .. " " .. ide))
hl.bind(mainMod .. " + E",          hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + B",          hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + R",          hl.dsp.exec_cmd("qs ipc -p ~/.config/hypr/velora/quickshell call applauncher apps"))
hl.bind(mainMod .. " + T",          hl.dsp.exec_cmd("qs ipc -p ~/.config/hypr/velora/quickshell call theme open"))
hl.bind(mainMod .. " + C",          hl.dsp.exec_cmd("qs ipc -p ~/.config/hypr/velora/quickshell call controlcenter toggle"))
hl.bind(mainMod .. " + SHIFT + L",  hl.dsp.exec_cmd("hyprlock --config ~/.config/hypr/velora/hyprlock/hyprlock.conf"))
hl.bind(mainMod .. " + CTRL + R",   hl.dsp.exec_cmd("pkill -x qs; while pgrep -x qs >/dev/null; do sleep 0.05; done; qs -p ~/.config/hypr/velora/quickshell"))
hl.bind(mainMod .. " + SHIFT + P",  hl.dsp.exec_cmd("omatunes"))
hl.bind(mainMod .. " + SHIFT + M",  hl.dsp.exec_cmd(notes))
---- utils ----
hl.bind("Print",                    hl.dsp.exec_cmd("hyprshot --mode region --clipboard-only")) --PrintScrin в буфер
hl.bind("SHIFT + Print",            hl.dsp.exec_cmd("hyprshot --mode region --output-folder ~/Изображения")) --PrintScrin на диск
---- hotkase ----
hl.bind(mainMod .. " + Q",          hl.dsp.window.close())
hl.bind(mainMod .. " + V",          hl.dsp.window.float({ action = "toggle" })) --float
hl.bind(mainMod .. " + F",          hl.dsp.window.fullscreen()) --fullscreen
hl.bind(mainMod .. " + P",          hl.dsp.window.pseudo()) --переключение в маленький размер
hl.bind(mainMod .. " + SHIFT + J",  hl.dsp.layout("togglesplit")) --переключение сплита
hl.bind(mainMod .. " + SHIFT + R",  hl.dsp.exit())
---- focus ----
hl.bind(mainMod .. " + H",          hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L",          hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K",          hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J",          hl.dsp.focus({ direction = "down" }))
---- workspace ----
-- С одним монитором доступны только 1–5. Клавиши 6–0
-- не создают и не переключают воркспейсы на второй монитор.
local function second_monitor_available()
    return #hl.get_monitors() >= 2
end

local function focus_scroll_workspace(step)
    if second_monitor_available() then
        hl.dispatch(hl.dsp.focus({
            workspace = step > 0 and "e+1" or "e-1",
        }))
        return
    end

    local workspace = hl.get_active_workspace()
    local id = workspace and workspace.id or 1
    if id < 1 or id > 5 then
        id = 1
    end

    local next = ((id - 1 + step) % 5) + 1
    hl.dispatch(hl.dsp.focus({ workspace = next }))
end

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    if i <= 5 then
        hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
        hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
    else
        hl.bind(mainMod .. " + " .. key, function()
            if second_monitor_available() then
                hl.dispatch(hl.dsp.focus({ workspace = i }))
            end
        end)
        hl.bind(mainMod .. " + SHIFT + " .. key, function()
            if second_monitor_available() then
                hl.dispatch(hl.dsp.window.move({ workspace = i }))
            end
        end)
    end
end
---- special workspace ----
hl.bind(mainMod .. " + S",          hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S",  hl.dsp.window.move({ workspace = "special:magic" }))
---- scroll workspace ----
hl.bind(mainMod .. " + mouse_down", function() focus_scroll_workspace(1) end)
hl.bind(mainMod .. " + mouse_up",   function() focus_scroll_workspace(-1) end)
---- move/resize LMB/RMB ----
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })


