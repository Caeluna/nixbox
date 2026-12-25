return {
  -- Theme
  -- { "Shatur/neovim-ayu" },
  -- { "LazyVim/LazyVim", opts = { colorscheme = "ayu-dark" } },

  -- Dashboard
  {
    "folke/snacks.nvim",
    opts = {
      image = { enabled = true },
      dashboard = {
        preset = {
          header = [[
 ██████╗ █████╗ ███████╗██╗     ██╗   ██╗███╗   ██╗ █████╗ 
██╔════╝██╔══██╗██╔════╝██║     ██║   ██║████╗  ██║██╔══██╗
██║     ███████║█████╗  ██║     ██║   ██║██╔██╗ ██║███████║
██║     ██╔══██║██╔══╝  ██║     ██║   ██║██║╚██╗██║██╔══██║
╚██████╗██║  ██║███████╗███████╗╚██████╔╝██║ ╚████║██║  ██║
 ╚═════╝╚═╝  ╚═╝╚══════╝╚══════╝ ╚═════╝ ╚═╝  ╚═══╝╚═╝  ╚═╝]],
        },
      },
    },
  },
  -- colorscheme
  {
    "folke/tokyonight.nvim",
    opts = {
      on_colors = function(c)
        local ok, n = pcall(function()
          return vim.json.decode(table.concat(vim.fn.readfile(vim.fn.expand("~/.cache/noctalia/palette.json")), "\n"))
        end)
        if not ok then
          return
        end
        c.bg, c.bg_highlight, c.bg_visual, c.border = n.bg, n.bg_line, n.bg_visual, n.border
        c.bg_dark, c.bg_float, c.bg_sidebar, c.bg_popup, c.bg_statusline =
          n.bg_dark, n.bg_dark, n.bg_dark, n.bg_dark, n.bg_dark
      end,
    },
  },
}
