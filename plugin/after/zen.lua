-- zen_mode.lua
-- Vanilla Neovim zen mode — no plugins required (Neovim 0.8+)
--
-- Toggle:  <leader>z  (normal mode)

local M = {}

local TEXT_WIDTH = 80
local NOTIFY = false -- notifications flash the cmdline when cmdheight=0

local api = vim.api

local _state = {}
local _active = false
local _center = nil
local _pads = {}

-- Window-local options (saved/restored on the writing window)
local WIN_OPTS = {
  'number',
  'relativenumber',
  'signcolumn',
  'foldcolumn',
  'cursorline',
  'colorcolumn',
  'statusline',
  'wrap',
  'linebreak',
  'breakindent',
}

-- Global options
local GLOBAL_OPTS = {
  'ruler',
  'showcmd',
  'cmdheight',
  'showtabline',
  'equalalways',
  'fillchars',
}

-- Run fn with all autocmds suppressed so plugins don't redraw mid-layout
local function quiet(fn)
  local saved = vim.o.eventignore
  vim.o.eventignore = 'all'
  local ok, err = pcall(fn)
  vim.o.eventignore = saved
  if not ok then
    error(err)
  end
end

local function set_wo(win, k, v)
  api.nvim_set_option_value(k, v, { scope = 'local', win = win })
end

local function get_wo(win, k)
  return api.nvim_get_option_value(k, { scope = 'local', win = win })
end

local function valid(win)
  return win ~= nil and api.nvim_win_is_valid(win)
end

local function save_state()
  _state = {}
  for _, k in ipairs(GLOBAL_OPTS) do
    _state[k] = vim.o[k]
  end
  for _, k in ipairs(WIN_OPTS) do
    _state[k] = get_wo(_center, k)
  end
end

local function restore_state()
  for _, k in ipairs(GLOBAL_OPTS) do
    vim.o[k] = _state[k]
  end
  local win = api.nvim_get_current_win()
  for _, k in ipairs(WIN_OPTS) do
    set_wo(win, k, _state[k])
  end
end

local function calc_pad()
  -- 2 columns are taken by the vertical separators
  return math.floor((vim.o.columns - TEXT_WIDTH - 2) / 2)
end

-- Create a blank padding window beside the writing window.
-- Never focuses it, never runs :enew, fires no autocmds.
local function make_pad_win(side, width)
  local buf = api.nvim_create_buf(false, true) -- unlisted scratch buffer
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].modifiable = false

  local win = api.nvim_open_win(buf, false, {
    split = side, -- 'left' | 'right'
    win = _center,
    width = width,
    noautocmd = true,
  })

  set_wo(win, 'number', false)
  set_wo(win, 'relativenumber', false)
  set_wo(win, 'signcolumn', 'no')
  set_wo(win, 'foldcolumn', '0')
  set_wo(win, 'cursorline', false)
  set_wo(win, 'colorcolumn', '')
  set_wo(win, 'statusline', ' ')
  set_wo(win, 'winfixwidth', true)
  set_wo(
    win,
    'winhighlight',
    'Normal:Normal,EndOfBuffer:Normal,StatusLine:Normal,StatusLineNC:Normal,WinSeparator:Normal,VertSplit:Normal'
  )
  return win
end

local function close_pads()
  for _, win in pairs(_pads) do
    if valid(win) then
      pcall(api.nvim_win_close, win, true)
    end
  end
  _pads = {}
end

local function build_pads(pad)
  if pad <= 0 then
    return
  end
  _pads.left = make_pad_win('left', pad)
  _pads.right = make_pad_win('right', pad)
  -- focus never left _center, so no cursor juggling needed
end

function M.enter()
  if _active then
    return
  end

  _center = api.nvim_get_current_win()
  save_state()

  quiet(function()
    vim.o.equalalways = false
    vim.o.ruler = false
    vim.o.showcmd = false
    vim.o.showtabline = 0
    vim.opt.fillchars:append { vert = ' ', eob = ' ' }

    set_wo(_center, 'number', false)
    set_wo(_center, 'relativenumber', false)
    set_wo(_center, 'signcolumn', 'no')
    set_wo(_center, 'foldcolumn', '0')
    set_wo(_center, 'cursorline', false)
    set_wo(_center, 'colorcolumn', '')
    set_wo(_center, 'statusline', '%f')
    set_wo(_center, 'wrap', true)
    set_wo(_center, 'linebreak', true)
    set_wo(_center, 'breakindent', true)

    -- Close every other split; keep only the writing window
    vim.cmd 'only'

    build_pads(calc_pad())

    -- Last, so the cmdline doesn't resize mid-layout
    vim.o.cmdheight = 0
  end)

  _active = true
  if NOTIFY then
    vim.notify('Zen mode ON', vim.log.levels.INFO)
  end
end

-- Adjust padding in place (no teardown) — used on terminal resize
function M.relayout()
  if not _active then
    return
  end
  if not valid(_center) then
    return
  end
  quiet(function()
    local pad = calc_pad()
    if pad > 0 and valid(_pads.left) and valid(_pads.right) then
      api.nvim_win_set_width(_pads.left, pad)
      api.nvim_win_set_width(_pads.right, pad)
    else
      close_pads()
      build_pads(pad)
    end
  end)
end

function M.exit()
  if not _active then
    return
  end

  quiet(function()
    close_pads() -- by id, so we never close the writing window by accident
    if valid(_center) then
      api.nvim_set_current_win(_center)
    end
    restore_state()
  end)

  _active = false
  _center = nil
  if NOTIFY then
    vim.notify('Zen mode OFF', vim.log.levels.INFO)
  end
end

function M.toggle()
  if _active then
    M.exit()
  else
    M.enter()
  end
end

function M.is_active()
  return _active
end

vim.keymap.set('n', '<leader>z', M.toggle, { desc = 'Toggle Zen mode' })

-- Re-center on terminal resize without rebuilding everything
vim.api.nvim_create_autocmd('VimResized', {
  group = vim.api.nvim_create_augroup('ZenMode', { clear = true }),
  callback = M.relayout,
})

return M
