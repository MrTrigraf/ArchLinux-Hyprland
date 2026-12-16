-- ============================================================================
-- velora/themes/tokyo-night/nvim.lua
-- Палитра темы tokyo-night для Neovim.
--
-- Набор ключей повторяет эталон Velora: 51 ключ, который нужен
-- тёмному варианту `ink` плагина kanagawa-paper.nvim и конфигу nvim.
-- Значения взяты из схемы Tokyo Night (night/storm) и файла
-- `theme.conf` этой темы.
--
-- Где в схеме нет нужного оттенка, значение получено смешением
-- базового цвета с фоном или осветлением. Такие ключи помечены
-- словом «производный».
--
-- Ключ `## nvim` в theme.conf не используется: файл читается
-- через `themes/current/nvim.lua`.
-- ============================================================================

return {
  palette = {
    -- Фоны: от самого тёмного к светлому.
    sumiInkn1 = "#0C0E14", -- bg_dark1
    sumiInk0 = "#15161e", -- терминал color0
    sumiInk1 = "#16161e", -- bg_dark
    sumiInk2 = "#1b1e2d", -- bg_dark1 из варианта storm
    sumiInk3 = "#1a1b26", -- bg, основной фон
    sumiInk4 = "#24283b", -- bg варианта storm, статус-строка, попапы
    sumiInk5 = "#292e42", -- bg_highlight, визуальный выбор, индентация
    sumiInk6 = "#3b4261", -- fg_gutter, непечатные символы, ползунок
    waveBlue1 = "#1f2335", -- фон заголовков markdown

    -- Фоновые оттенки диффов и плагинов.
    winterGreen = "#2E3630", -- производный: green, смешан с фоном
    winterYellow = "#423933", -- производный: yellow, смешан с фоном
    winterRed = "#462D3B", -- производный: red, смешан с фоном

    -- Текст.
    fujiWhite = "#c0caf5", -- fg, основной текст
    oldWhite = "#a9b1d6", -- fg_dark, текст плавающих окон
    fujiGray = "#565f89", -- comment
    dragonGray = "#a9b1d6", -- fg_dark, параметры
    dragonGray2 = "#737aa2", -- dark5, пунктуация, приглушённый текст
    dragonGray3 = "#545c7e", -- dark3, свёрнутые строки
    katanaGray = "#545c7e", -- dark3, устаревший код

    -- Тёмные оттенки для инверсии и рамок.
    dragonBlack2 = "#292e42", -- bg_highlight, инвертированный текст
    dragonBlack3 = "#16161e", -- bg_dark, тёмный текст
    dragonBlack5 = "#414868", -- terminal_black, терминал black
    dragonBlack6 = "#3b4261", -- fg_gutter, рамки

    -- Акценты.
    dragonYellow = "#e0af68", -- yellow, главный акцент
    dragonOrange = "#ff9e64", -- orange
    dragonOrange2 = "#c67d55", -- производный: orange, смешан с фоном
    dragonRed = "#f7768e", -- red
    dragonGreen = "#9ece6a", -- green
    dragonGreen2 = "#add580", -- производный: green светлее, строки
    dragonGreen3 = "#7da159", -- производный: green темнее, docstring
    dragonAqua = "#7dcfff", -- cyan, типы и hint
    dragonBlue = "#7aa2f7", -- blue, info и акцент
    dragonBlue2 = "#2ac3de", -- blue1, функции
    dragonBlue5 = "#3d59a1", -- blue0, терминал blue
    dragonViolet = "#9d7cd8", -- purple, statement
    dragonPink = "#bb9af7", -- magenta, ключевые слова, числа
    dragonWhite = "#c0caf5", -- fg, активный таб
    dragonAsh = "#737aa2", -- dark5, rainbow 6
    dragonTeal = "#89ddff", -- blue5, rainbow 7
    springViolet1 = "#8369b4", -- производный: purple, смешан с фоном
    oniViolet = "#9d7cd8", -- purple, рамки Telescope, корень дерева
    springGreen = "#9ece6a", -- green, заголовок markdown H3
    surimiOrange = "#ff9e64", -- orange, ошибки Mason
    waveRed = "#db4b4b", -- red1, предупреждения Mason
    waveAqua1 = "#41a6b5", -- green2, accent3
    waveAqua2 = "#7dcfff", -- cyan, метки

    -- Дополнительные ключи конфига nvim (overrides и nvim-tree).
    autumnYellow = "#cca061", -- производный: yellow, смешан с фоном
    boatYellow2 = "#C89D60", -- производный: yellow, приглушённый
    crystalBlue = "#3d59a1", -- blue0, папки src, db, migration
    sakuraPink = "#f7768e", -- red, папка styles
    springBlue = "#7aa2f7", -- blue, .go, папки cmd, api, http
  },
}
