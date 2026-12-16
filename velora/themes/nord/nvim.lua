-- ============================================================================
-- velora/themes/nord/nvim.lua
-- Палитра темы nord для Neovim.
--
-- Схема — Nord: nord0 #2E3440, nord1 #3B4252, nord2 #434C5E, nord3 #4C566A,
-- nord4 #D8DEE9, nord7 #8FBCBB, nord8 #88C0D0, nord9 #81A1C1, nord10 #5E81AC,
-- nord11 #BF616A, nord12 #D08770, nord13 #EBCB8B, nord14 #A3BE8C, nord15 #B48EAD.
--
-- Набор ключей повторяет эталон Velora: 51 ключ, который нужен
-- тёмному варианту `ink` плагина kanagawa-paper.nvim и конфигу nvim.
--
-- Где в схеме нет нужного оттенка, значение получено смешением
-- базового цвета с фоном. Такие ключи помечены словом «производный».
--
-- Ключ `## nvim` в theme.conf не используется: файл читается
-- через `themes/current/nvim.lua`.
-- ============================================================================

return {
  palette = {
    -- Фоны: от самого тёмного к светлому.
    sumiInkn1 = "#21252E", -- производный: nord0, затемнён
    sumiInk0 = "#252A33", -- производный: nord0, затемнён слабее
    sumiInk1 = "#282D38", -- производный: nord0, затемнён ещё слабее
    sumiInk2 = "#2B303C", -- производный: nord0, самый близкий к фону
    sumiInk3 = "#2E3440", -- nord0, основной фон
    sumiInk4 = "#3B4252", -- nord1, статус-строка, попапы
    sumiInk5 = "#434C5E", -- nord2, визуальный выбор, индентация
    sumiInk6 = "#4C566A", -- nord3, непечатные символы, ползунок
    waveBlue1 = "#3A475B", -- производный: nord10, смешан с nord0

    -- Фоновые оттенки диффов и плагинов.
    winterGreen = "#39463F", -- производный: зелёный оттенок nord14
    winterYellow = "#4A463C", -- производный: тёплый оттенок nord13
    winterRed = "#493139", -- производный: красный оттенок nord11

    -- Текст.
    fujiWhite = "#D8DEE9", -- nord4, основной текст
    oldWhite = "#E5E9F0", -- nord5, текст плавающих окон
    fujiGray = "#616E88", -- nord3_bright, комментарии
    dragonGray = "#AEB4BF", -- производный: nord4, смешан с nord0
    dragonGray2 = "#949AA5", -- производный: nord4, смешан сильнее
    dragonGray3 = "#7A818C", -- производный: nord4, свёрнутые строки
    katanaGray = "#737F97", -- производный: nord3_bright, светлее

    -- Тёмные оттенки для инверсии и рамок.
    dragonBlack2 = "#2E3440", -- nord0, инвертированный текст
    dragonBlack3 = "#272C36", -- производный: nord0, затемнён
    dragonBlack5 = "#3B4252", -- nord1, терминал black
    dragonBlack6 = "#434C5E", -- nord2, рамки

    -- Акценты.
    dragonYellow = "#EBCB8B", -- nord13, главный акцент
    dragonOrange = "#D08770", -- nord12
    dragonOrange2 = "#A87264", -- производный: nord12, смешан с nord0
    dragonRed = "#BF616A", -- nord11
    dragonGreen = "#A3BE8C", -- nord14
    dragonGreen2 = "#B1C89D", -- производный: nord14, светлее
    dragonGreen3 = "#89A07B", -- производный: nord14, темнее
    dragonAqua = "#8FBCBB", -- nord7, типы, special, hint
    dragonBlue = "#81A1C1", -- nord9, info, дифф-текст
    dragonBlue2 = "#88C0D0", -- nord8, функции
    dragonBlue5 = "#5E81AC", -- nord10, терминал blue
    dragonViolet = "#B48EAD", -- nord15, statement, сепаратор окон
    dragonPink = "#BD9CB7", -- производный: nord15, светлее
    dragonWhite = "#E5E9F0", -- nord5, активный таб
    dragonAsh = "#616E88", -- nord3_bright, rainbow 6
    dragonTeal = "#A3C8C7", -- производный: nord7, светлее, rainbow 7
    springViolet1 = "#997C97", -- производный: nord15, смешан с nord0
    oniViolet = "#B48EAD", -- nord15, рамки Telescope
    springGreen = "#A3BE8C", -- nord14, заголовок markdown H3
    surimiOrange = "#D79985", -- производный: nord12, светлее
    waveRed = "#C7747C", -- производный: nord11, светлее
    waveAqua1 = "#88C0D0", -- nord8, accent3
    waveAqua2 = "#8FBCBB", -- nord7, метки

    -- Дополнительные ключи конфига nvim (overrides и nvim-tree).
    autumnYellow = "#D4B982", -- производный: nord13, приглушённый
    boatYellow2 = "#DBA27B", -- производный: nord12 и nord13, смесь
    crystalBlue = "#5E81AC", -- nord10, папки src, db, migration
    sakuraPink = "#D29097", -- производный: nord11, светлее
    springBlue = "#81A1C1", -- nord9, .go, папки cmd, api, http
  },
}
