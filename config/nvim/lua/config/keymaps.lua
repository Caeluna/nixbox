-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
local map = vim.keymap.set

-- Copy (Ctrl + c) vào clipboard hệ thống ở chế độ Visual
map("v", "<C-c>", '"+y', { desc = "Copy to system clipboard" })

-- Paste (Ctrl + v) từ clipboard hệ thống ở chế độ Normal, Visual và Insert
map("n", "<C-v>", '"+p', { desc = "Paste from system clipboard" })
map("v", "<C-v>", '"+p', { desc = "Paste from system clipboard" })
map("i", "<C-v>", "<C-r>+", { desc = "Paste from system clipboard" })

-- Chuyển Visual Block mode sang Ctrl + q (vì Ctrl + v đã dùng để dán)
map("n", "<C-q>", "<C-v>", { desc = "Visual Block mode" })
