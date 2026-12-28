-- =========================================================
-- Markdown: render-markdown.nvim
-- Oculta asteriscos/numerales y renderiza encabezados, listas,
-- tablas, citas, callouts, código, enlaces y fórmulas LaTeX.
-- Requiere parsers treesitter: markdown, markdown_inline y latex
-- (los garantiza core/treesitter.lua) y latex2text (pylatexenc,
-- inyectado en el PATH del wrapper de Nix) para las fórmulas.
-- =========================================================
local ok, render_md = pcall(require, "render-markdown")
if ok then
  render_md.setup({
    -- Fórmulas LaTeX: latex2text viene de pyLaTeXenc (ver _impl/home.nix).
    latex = { enabled = true },

    heading = {
      sign = false,
      icons = { "󰎤 ", "󰎧 ", "󰎪 ", "󰎭 ", "󰎱 ", "󰎳 " },
      width = "full",
      min_width = 30,
      border = { true, true, false, false, false, false },
    },
    -- Jerarquía visual: línea guía a la izquierda del contenido según
    -- el nivel de encabezado (los títulos quedan al margen).
    indent = {
      enabled = true,
      per_level = 2,
      skip_level = 1,
      skip_heading = true,
    },
    -- Listas: viñetas finas; tablas con bordes redondeados; citas y
    -- separadores usan los colores RenderMarkdown* del tema base16.
    bullet = {
      icons = { "▸", "▹", "•", "◦" },
      left_pad = 0,
      right_pad = 1,
    },
    quote = {
      icon = "▋",
      repeat_linebreak = false,
    },
    dash = {
      icon = "─",
      width = "full",
    },
    pipe_table = {
      preset = "round",
      cell = "padded",
    },
    code = {
      enabled = true,
      render_modes = false,
      sign = true,
      conceal_delimiters = true,
      language = true,
      position = "left",
      language_icon = true,
      language_name = true,
      language_info = true,
      language_pad = 0,
      disable = {},
      disable_background = { "diff" },
      background_inset = 1,
      width = "full",
      left_margin = 0,
      left_pad = 0,
      right_pad = 0,
      min_width = 0,
      border = "hide",
      language_border = "█",
      language_left = "",
      language_right = "",
      above = "▄",
      below = "▀",
      inline = true,
      inline_left = "",
      inline_right = "",
      inline_pad = 0,
      priority = 140,
      highlight = "RenderMarkdownCode",
      highlight_info = "RenderMarkdownCodeInfo",
      highlight_language = nil,
      highlight_border = "RenderMarkdownCodeBorder",
      highlight_fallback = "RenderMarkdownCodeFallback",
      highlight_inline = "RenderMarkdownCodeInline",
      highlight_inline_left = nil,
      highlight_inline_right = nil,
      style = "full",
    },
  })
end
