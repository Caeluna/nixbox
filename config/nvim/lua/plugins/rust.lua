return {
  -- Rust: use rust-analyzer from Nix PATH + clippy on save
  {
    "mrcjkb/rustaceanvim",
    opts = {
      server = {
        default_settings = {
          ["rust-analyzer"] = {
            check = {
              command = "clippy",
            },
          },
        },
      },
    },
  },

  -- TOML (Cargo.toml): taplo from Nix PATH
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        taplo = {},
      },
    },
  },
}
