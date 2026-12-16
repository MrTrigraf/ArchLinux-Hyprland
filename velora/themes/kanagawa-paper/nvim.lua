-- ============================================================================
-- velora/themes/kanagawa-paper/nvim.lua
-- Палитра темы для Neovim.
--
-- Один файл — один вариант темы. Здесь только ключи, которые нужны
-- тёмному варианту `ink` плагина kanagawa-paper.nvim (38 ключей)
-- плюс 13 ключей, которые использует конфиг nvim (overrides и nvim-tree).
-- Итого 51 ключ.
-- Ветки canvas и lotus сюда не входят: это другие варианты темы.
--
-- Набор ключей — эталон для остальных тем Velora.
-- Необязательно задавать все ключи: отсутствующий плагин берёт
-- из своей палитры по умолчанию.
--
-- Файл читает `lua/util/velora_theme.lua` в конфиге nvim через
-- `themes/current/nvim.lua`. Формат Lua, потому что nvim читает напрямую.
-- Файл — исходник темы, в THEME_DERIVED_FILES не входит.
-- ============================================================================

return {
  palette = {
    -- Фоны: от самого тёмного к светлому.
    sumiInkn1 = "#0f0f15",
    sumiInk0 = "#16161D",
    sumiInk1 = "#181820",
    sumiInk2 = "#1a1a22",
    sumiInk3 = "#1F1F28", -- основной фон
    sumiInk4 = "#2A2A37", -- статус-строка, попапы, плавающие окна
    sumiInk5 = "#363646", -- визуальный выбор, индентация
    sumiInk6 = "#54546D", -- непечатные символы, ползунок
    waveBlue1 = "#223249", -- фон заголовков markdown

    -- Фоновые оттенки диффов и плагинов.
    winterGreen = "#2B3328",
    winterYellow = "#49443C",
    winterRed = "#43242B",

    -- Текст.
    fujiWhite = "#DCD7BA", -- основной текст
    oldWhite = "#C8C093", -- текст плавающих окон, терминал white
    fujiGray = "#727169", -- комментарии
    dragonGray = "#a6a69c", -- параметры
    dragonGray2 = "#9e9b93", -- пунктуация, приглушённый текст
    dragonGray3 = "#7a8382", -- свёрнутые строки, колонка сворачивания
    katanaGray = "#717C7C", -- устаревший код

    -- Тёмные оттенки для инверсии и рамок.
    dragonBlack2 = "#1D1C19", -- инвертированный текст
    dragonBlack3 = "#181616", -- тёмный текст
    dragonBlack5 = "#393836", -- приглушённый текст, терминал black
    dragonBlack6 = "#625e5a", -- рамки

    -- Акценты.
    dragonYellow = "#c4b28a", -- главный акцент: режимы, идентификаторы
    dragonOrange = "#b6927b", -- константы, заголовки
    dragonOrange2 = "#9d7665", -- приглушённый оранжевый
    dragonRed = "#c4746e", -- операторы, ошибки, вставка
    dragonGreen = "#699469", -- добавлено, успех
    dragonGreen2 = "#8a9a7b", -- строки
    dragonGreen3 = "#717e67", -- docstring
    dragonAqua = "#8ea49e", -- типы, special, hint
    dragonBlue = "#658594", -- info, дифф-текст, индикатор таба
    dragonBlue2 = "#859fac", -- функции
    dragonBlue5 = "#435965", -- терминал blue, конфликт theirs
    dragonViolet = "#8992a7", -- statement, сепаратор окон
    dragonPink = "#a292a3", -- ключевые слова, числа
    dragonWhite = "#c5c9c5", -- активный таб
    dragonAsh = "#737c73", -- rainbow 6
    dragonTeal = "#949fb5", -- rainbow 7
    springViolet1 = "#938AA9", -- visual mode, фон поиска
    oniViolet = "#957FB8", -- фиолетовые акценты, рамки Telescope
    springGreen = "#98BB6C", -- заголовок markdown H3
    surimiOrange = "#FFA066", -- ошибки Mason, спецэлемент дашборда
    waveRed = "#E46876", -- предупреждения Mason
    waveAqua1 = "#6A9589", -- accent3
    waveAqua2 = "#7AA89F", -- метки

    -- Дополнительные ключи конфига nvim (overrides и nvim-tree).
    autumnYellow = "#DCA561", -- изменённые значки git, .toml
    boatYellow2 = "#C0A36E", -- .json, папка utils
    crystalBlue = "#7E9CD8", -- папки src, db, migration
    sakuraPink = "#D27E99", -- папка styles
    springBlue = "#7FB4CA", -- .go, папки cmd, api, http
  },
}
