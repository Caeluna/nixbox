return {
  -- disable Mason
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },

  -- LSP: use nixd
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        nil_ls = { enabled = false },
        nixd = {},
      },
    },
  },

  -- Lint
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters_by_ft = {
        nix = { "statix", "deadnix" },
      },
      linters = {
        statix = {
          args = {
            "check",
            "-o",
            "errfmt",
            "--stdin",
            "--config",
            vim.fn.stdpath("config") .. "/statix.toml",
          },
        },
      },
    },
  },
}
