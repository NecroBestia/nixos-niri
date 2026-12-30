-- =========================================================
-- Edición: terminal flotante, múltiples cursores y mini.surround
-- =========================================================

-- Terminal flotante (toggleterm) — centrado, 82% x 76%, borde redondeado
-- del tema, winbar con nombre y fondo ligeramente translúcido.
local term_ok, toggleterm = pcall(require, "toggleterm")
if term_ok then
  toggleterm.setup({
    size = 20,
    open_mapping = [[<c-\>]], -- atajo global por si acaso
    hide_numbers = true,
    shade_filetypes = {},
    shade_terminals = false, -- usa NormalFloat/Normal del tema sin oscurecer
    start_in_insert = true,
    insert_mappings = true,
    terminal_mappings = true,
    direction = "float", -- estética flotante
    -- Abre (o mueve) la terminal al directorio del archivo desde el
    -- que se invoca. on_open corre con la terminal ya enfocada, así
    -- que el archivo se busca en la ventana de origen, no en "%".
    on_open = function(term)
      local ui = require("toggleterm.ui")
      local origin = ui.get_origin_window()
      local dir = vim.fn.getcwd()
      if origin and vim.api.nvim_win_is_valid(origin) then
        local buf = vim.api.nvim_win_get_buf(origin)
        local name = vim.api.nvim_buf_get_name(buf)
        if name ~= "" and not name:match("^term://") then
          dir = vim.fn.fnamemodify(name, ":p:h")
        end
      end
      if vim.fn.isdirectory(dir) == 1 then
        term:change_dir(dir)
      end
    end,
    float_opts = {
      border = "rounded",
      title_pos = "left",
      winblend = 8,
      width = function(_term) return math.max(60, math.floor(vim.o.columns * 0.82)) end,
      height = function(_term) return math.max(15, math.floor(vim.o.lines * 0.76)) end,
    },
    highlights = {
      NormalFloat = { link = "NormalFloat" },
      FloatBorder = { link = "FloatBorder" },
    },
    winbar = {
      enabled = true,
      name_formatter = function(term) return ("  %s  "):format(term:_display_name()) end,
    },
  })
  -- En un archivo normal: <leader>tt abre la terminal flotante.
  vim.keymap.set("n", "<leader>tt", function()
    if vim.bo.buftype ~= "terminal" then
      vim.cmd("ToggleTerm")
    end
  end, { desc = "Abrir Terminal Flotante" })
  -- En la terminal (insertar o normal): <leader>tt sale modo terminal
  vim.keymap.set("t", "<leader>tt", "<C-\\><C-n>", { desc = "Terminal: salir de insertar" })
  -- <leader> + Esc oculta la terminal flotante (insertar o normal)
  vim.keymap.set({ "n", "t" }, "<leader><Esc>", function()
    if vim.bo.buftype == "terminal" then
      vim.cmd("ToggleTerm")
    end
  end, { desc = "Ocultar Terminal Flotante" })
  vim.keymap.set("n", "<leader>th", "<cmd>ToggleTerm direction=horizontal size=14<CR>", { desc = "Terminal horizontal" })
end

-- Múltiples cursores (multicursor.nvim)
local mc_ok, mc = pcall(require, "multicursor-nvim")
if mc_ok then
  mc.setup()

  local set = vim.keymap.set

  -- <Ctrl + n>: añade un cursor a la siguiente coincidencia de la palabra bajo el cursor
  set({ "n", "v" }, "<C-n>", function() mc.matchAddCursor(1) end, { desc = "Añadir cursor a coincidencia" })

  -- <Ctrl + s>: salta la coincidencia actual y busca la siguiente
  set({ "n", "v" }, "<C-s>", function() mc.matchSkipCursor(1) end, { desc = "Saltar esta coincidencia" })

  -- <Ctrl + Flechas>: añadir cursores directamente arriba o abajo
  set({ "n", "v" }, "<C-Up>", function() mc.lineAddCursor(-1) end, { desc = "Añadir cursor arriba" })
  set({ "n", "v" }, "<C-Down>", function() mc.lineAddCursor(1) end, { desc = "Añadir cursor abajo" })

  -- <Esc> limpia los cursores al terminar; si no hay cursores, actúa como
  -- nohlsearch. Nota: esto sobreescribe el no-op nativo de <Esc> en modo normal.
  set("n", "<Esc>", function()
    if mc.hasCursors() then
      mc.clearCursors()
    else
      vim.cmd("nohlsearch")
    end
  end, { desc = "Limpiar cursores" })
end

-- mini.surround: añadir/quitar/reemplazar comillas y brackets
-- (sa/sd/sr/sf/sF/sh + s<lnum> para saltar)
local surround_ok, surround = pcall(require, "mini.surround")
if surround_ok then
  surround.setup()
end
