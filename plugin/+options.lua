vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.o.autoindent = true
vim.o.breakindent = true
vim.o.clipboard = 'unnamedplus'
vim.o.cmdheight = 0
vim.o.completeopt = { 'noselect', 'fuzzy', 'menuone' }
vim.o.cursorline = true
vim.o.expandtab = true
vim.o.ignorecase = true -- Unless \C
vim.o.inccommand = 'split'
vim.o.laststatus = 3
vim.o.list = true
vim.o.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.o.mouse = 'a'
vim.o.number = true
vim.o.scrolloff = 10
vim.o.shiftwidth = 4
vim.o.signcolumn = 'yes'
vim.o.smartcase = true
vim.o.smartindent = true
vim.o.softtabstop = 4
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.tabstop = 4
vim.o.timeoutlen = 300
vim.o.undofile = true
vim.o.updatetime = 250
vim.o.winborder = 'rounded'

vim.diagnostic.config {
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = ' ',
      [vim.diagnostic.severity.WARN] = ' ',
      [vim.diagnostic.severity.INFO] = ' ',
      [vim.diagnostic.severity.HINT] = '',
    },
  },
  -- virtual_lines = true,
  -- virtual_text = true,
}
