local function get(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end

local function setup_hl()
  local bg = get('Normal').bg
  local dim = get('Comment').fg

  -- borderless statusline that blends into the editor background
  vim.api.nvim_set_hl(0, 'StatusLine', { fg = dim, bg = bg })
  vim.api.nvim_set_hl(0, 'StatusLineNC', { fg = dim, bg = bg })
  vim.api.nvim_set_hl(0, 'StlFile', { fg = get('Normal').fg, bg = bg })

  local pills = {
    N = 'Function',
    I = 'String',
    V = 'Keyword',
    R = 'DiagnosticError',
    C = 'Constant',
    T = 'String',
  }
  for key, group in pairs(pills) do
    vim.api.nvim_set_hl(0, 'StlMode' .. key, {
      fg = bg or 'NONE',
      bg = get(group).fg,
      bold = true,
    })
  end
end

setup_hl()
vim.api.nvim_create_autocmd('ColorScheme', { callback = setup_hl })

---@class Modules
local M = {}

---@param s string
---@param hl string
---@return string
M.set_hl = function(s, hl)
  return string.format('%%#%s#%s%%*', hl, s)
end

local modes = {
  n = { 'NORMAL', 'N' },
  i = { 'INSERT', 'I' },
  v = { 'VISUAL', 'V' },
  V = { 'V-LINE', 'V' },
  ['\22'] = { 'V-BLOCK', 'V' },
  s = { 'SELECT', 'V' },
  R = { 'REPLACE', 'R' },
  c = { 'COMMAND', 'C' },
  t = { 'TERMINAL', 'T' },
}

M.get_mode = function()
  local m = modes[vim.fn.mode():sub(1, 1)] or modes.n
  return m[1], 'StlMode' .. m[2]
end

M.mode = function()
  local mess, hl = M.get_mode()
  return M.set_hl(' ' .. mess .. ' ', hl)
end

M.git = function()
  if
    not (vim.bo.buftype == '' and vim.b.gitsigns_head and vim.b.gitsigns_status)
  then
    return ''
  end
  local status = vim.b.gitsigns_status ~= '' and ' ' .. vim.b.gitsigns_status
    or ''
  return M.set_hl(string.format(' %s%s ', vim.b.gitsigns_head, status), 'Added')
end

M.fileflags = function()
  return (vim.bo.modified and ' [+]' or '')
    .. ((not vim.bo.modifiable or vim.bo.readonly) and ' \u{f023}' or '')
end

M.icon_hl = function(filetype)
  local ok, icons = pcall(require, 'mini.icons')
  if not ok then
    return '', 'StatusLine'
  end
  return icons.get('filetype', filetype)
end

M.fileinfo = function()
  if vim.bo.filetype == '' or vim.bo.buftype ~= '' then
    return ''
  end
  local ft = vim.bo.filetype
  local icon, hl = M.icon_hl(ft)
  -- fileencoding is '' for most buffers, and '' is truthy in Lua, so `or` never fell back
  local encoding = vim.bo.fileencoding ~= '' and vim.bo.fileencoding
    or vim.o.encoding
  local format = vim.bo.fileformat == 'dos' and 'CRLF'
    or vim.bo.fileformat == 'unix' and 'LF'
    or 'CR'
  return M.set_hl(icon .. ' ' .. ft, hl) .. ' ' .. encoding .. ' ' .. format
end

local diagnostic_levels = {
  [vim.diagnostic.severity.ERROR] = {
    sign = '\u{f057}',
    hl = 'DiagnosticSignError',
  },
  [vim.diagnostic.severity.WARN] = {
    sign = '\u{f071}',
    hl = 'DiagnosticSignWarn',
  },
  [vim.diagnostic.severity.INFO] = {
    sign = '\u{f05a}',
    hl = 'DiagnosticSignInfo',
  },
  [vim.diagnostic.severity.HINT] = {
    sign = '\u{f0eb}',
    hl = 'DiagnosticSignHint',
  },
}

M.diagnostics_for = function(severity)
  local count = vim.diagnostic.count(0)[severity] or 0
  if count == 0 then
    return ''
  end
  local level = diagnostic_levels[severity]
  return string.format('%s %d ', M.set_hl(level.sign, level.hl), count)
end

M.diagnostics = function()
  if vim.bo.buftype ~= '' or #vim.lsp.get_clients { bufnr = 0 } == 0 then
    return ''
  end
  return table.concat {
    M.diagnostics_for(vim.diagnostic.severity.ERROR),
    M.diagnostics_for(vim.diagnostic.severity.WARN),
    M.diagnostics_for(vim.diagnostic.severity.INFO),
    M.diagnostics_for(vim.diagnostic.severity.HINT),
  }
end

---@return string
function Statusline()
  local _, mode_hl = M.get_mode()

  return table.concat {
    M.mode(),
    ' ',
    M.set_hl('%f', 'StlFile'),
    M.fileflags(),
    ' ',
    M.git(),
    '%<', -- truncate here
    '%=', -- right-align the rest
    M.diagnostics(),
    M.fileinfo(),
    ' ',
    M.set_hl(' %l:%v ', mode_hl),
  }
end

vim.o.statusline = '%!v:lua.Statusline()'
