local function biome()
  return vim.fs.find({ "node_modules/.bin/biome" }, { upward = true })[1] or "biome"
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      opts.servers = opts.servers or {}
      opts.servers.biome = vim.tbl_deep_extend("force", opts.servers.biome or {}, {
        cmd = { biome(), "lsp-proxy" },
      })
    end,
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      opts.formatters = opts.formatters or {}
      opts.formatters["biome-check"] = vim.tbl_deep_extend("force", opts.formatters["biome-check"] or {}, {
        command = biome(),
        require_cwd = true,
      })
    end,
  },
}
