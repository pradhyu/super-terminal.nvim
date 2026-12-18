local config = require("terminal_enhancement.config")

local M = {}

M._buf = nil
M._win = nil
M._line_actions = {}
M._ns = vim.api.nvim_create_namespace("super_terminal_help")
M._augroup = vim.api.nvim_create_augroup("SuperTerminalCheatsheet", { clear = true })

local function hl_fg(name, fallback)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
  return (ok and hl and hl.fg) or fallback
end

function M.setup_highlights()
  local normal_fg = hl_fg("NormalFloat", hl_fg("Normal", nil))
  local defs = {
    SuperTermHelpIcon = { fg = hl_fg("Keyword", 0xbe95ff), bold = true },
    SuperTermHelpTitle = { fg = hl_fg("Title", 0x8cb6ff), bold = true },
    SuperTermHelpRule = { fg = hl_fg("FloatBorder", hl_fg("Comment", 0x6e6f70)) },
    SuperTermHelpSec1 = { fg = hl_fg("DiagnosticInfo", 0x78a9ff), bold = true },
    SuperTermHelpSec2 = { fg = hl_fg("DiagnosticOk", 0x25be6a), bold = true },
    SuperTermHelpSec3 = { fg = hl_fg("DiagnosticWarn", 0xe0af68), bold = true },
    SuperTermHelpSec4 = { fg = hl_fg("DiagnosticError", 0xee5396), bold = true },
    SuperTermHelpSec5 = { fg = hl_fg("DiagnosticHint", 0x3ddbd9), bold = true },
    SuperTermHelpKey = { fg = hl_fg("Identifier", 0x33b1ff), bold = true },
    SuperTermHelpSpecialKey = { fg = hl_fg("Constant", 0x5ae0df), bold = true },
    SuperTermHelpCmd = { fg = hl_fg("Keyword", 0xbe95ff), bold = true },
    SuperTermHelpSep = { fg = hl_fg("Comment", 0x6e6f70) },
    SuperTermHelpDesc = { fg = normal_fg },
    SuperTermHelpNote = { fg = hl_fg("Comment", 0x8890a0), italic = true },
    SuperTermHelpFooterKey = { fg = hl_fg("DiagnosticOk", 0x25be6a), bold = true },
    SuperTermHelpFooterText = { fg = hl_fg("Comment", 0x8890a0) },
  }
  for group, spec in pairs(defs) do
    pcall(vim.api.nvim_set_hl, 0, group, spec)
  end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = M._augroup,
  callback = M.setup_highlights,
})

local function add_hl(buf, row0, cs, ce, group)
  if ce > cs then
    pcall(vim.api.nvim_buf_set_extmark, buf, M._ns, row0, cs, { end_row = row0, end_col = ce, hl_group = group })
  end
end

local function highlight_key(buf, row0, start_col, key_str)
  local ke = start_col + #key_str
  if key_str:sub(1, 1) == ":" then
    add_hl(buf, row0, start_col, ke, "SuperTermHelpCmd")
    return
  end
  add_hl(buf, row0, start_col, ke, "SuperTermHelpKey")
  local pos = 1
  while true do
    local s, e = key_str:find("<[^>]+>", pos)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "SuperTermHelpSpecialKey")
    pos = e + 1
  end
  pos = 1
  while true do
    local s, e = key_str:find(" / ", pos, true)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "SuperTermHelpSep")
    pos = e + 1
  end
end

local function highlight_desc(buf, row0, start_col, desc_str)
  add_hl(buf, row0, start_col, start_col + #desc_str, "SuperTermHelpDesc")
  local pos = 1
  while true do
    local s, e = desc_str:find("%b()", pos)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "SuperTermHelpNote")
    pos = e + 1
  end
end

function M.close()
  if M._win and vim.api.nvim_win_is_valid(M._win) then
    pcall(vim.api.nvim_win_close, M._win, true)
  end
  M._win = nil
  if M._buf and vim.api.nvim_buf_is_valid(M._buf) then
    pcall(vim.api.nvim_buf_delete, M._buf, { force = true })
  end
  M._buf = nil
  M._line_actions = {}
end

function M.open()
  M.close()
  M.setup_highlights()

  local te = require("terminal_enhancement")

  local sections = {
    {
      title = "Terminals, Switching & Layout",
      icon = "󰆍",
      hl = "SuperTermHelpSec1",
      items = {
        { key = "<leader>tl / <leader>ts / <A-t>", desc = "Live Terminal Switcher & Fuzzy Filter", run = function() te.filter_interactive() end },
        { key = ":TermToggle [float|h|v]", desc = "Toggle Persistent Terminal Window", run = function() te.toggle() end },
        { key = "<leader>tz / <M-z>", desc = "Toggle Terminal Zoom / Maximize", run = function() require("terminal_enhancement.ui.window").toggle_zoom() end },
        { key = "<leader>tB", desc = "Open Terminal Directly as Full Buffer", run = function() te.open_as_buffer() end },
        { key = "<leader>tr", desc = "Rename Active or Selected Terminal", run = function() require("terminal_enhancement.core.terminal").rename_interactive() end },
        { key = ":TermUnhide / :TermHideAll", desc = "Multi-Select Unhide Picker / Hide All Windows", run = function() te.unhide_picker() end },
      },
    },
    {
      title = "Smart Sending & Joined Multi-Line Execution",
      icon = "󰑊",
      hl = "SuperTermHelpSec2",
      items = {
        { key = "<leader>tj1", desc = "Send Lines Combined Into Single Line", run = function() te.send_joined(nil, nil, "join_single") end },
        { key = "<leader>tj\\", desc = "Send Lines Joined with Bash \\ Continuation", run = function() te.send_joined(nil, nil, "join_backslash") end },
        { key = "<leader>tj`", desc = "Send Lines Joined with PowerShell ` Continuation", run = function() te.send_joined(nil, nil, "join_backtick") end },
        { key = "<leader>tj&", desc = "Send Lines Chained with &&", run = function() te.send_joined(nil, nil, "join_and") end },
        { key = ":TermPrompt", desc = "Open Ghost-Text Command Prompt Modal", run = function() te.prompt() end },
        { key = ":TermHistory", desc = "Inspect Command Execution Outcome History", run = function() te.show_history() end },
      },
    },
    {
      title = "Process Control, Signals & Lazy Scrollback",
      icon = "󰓛",
      hl = "SuperTermHelpSec3",
      items = {
        { key = "<leader>ti", desc = "Send Interrupt (Ctrl+C / SIGINT) to Terminal", run = function() require("terminal_enhancement.core.terminal").send_interrupt() end },
        { key = "<leader>tk", desc = "Interactive Kill / Terminate Terminal Picker", run = function() require("terminal_enhancement.core.terminal").kill_interactive() end },
        { key = "<leader>tp", desc = "Kill Process Listening on Port (Bash/PowerShell)", run = function() require("terminal_enhancement.core.terminal").kill_port_interactive() end },
        { key = "<leader>tX", desc = "Clean All Hidden Background Terminal Buffers", run = function() require("terminal_enhancement.core.terminal").kill_hidden() end },
        { key = "<leader>tS / gS", desc = "Open Paged Lazy Terminal Scrollback Viewer", run = function() require("terminal_enhancement.core.lazy_scrollback").open_viewer() end },
      },
    },
    {
      title = "Tmux Multi-Host & Performance Modes",
      icon = "󰕮",
      hl = "SuperTermHelpSec4",
      items = {
        { key = "<leader>tT", desc = "Tmux Session Manager (Local / WSL / SSH)", run = function() require("terminal_enhancement.ui.tmux_picker").open() end },
        { key = "<leader>tM", desc = "Switch Tmux Target Host / VM", run = function() require("terminal_enhancement.ui.tmux_picker").switch_target_picker() end },
        { key = "<leader>tP", desc = "Instant Tmux Project / Zoxide Session", run = function() require("terminal_enhancement.ui.tmux_picker").open_project_picker() end },
        { key = "<leader>tE / <leader>tL", desc = "Toggle Enhancement ON/OFF / Lite Mode (Per Terminal)", run = function() require("terminal_enhancement.core.features").toggle_lite() end },
        { key = "<leader>tF", desc = "Interactive Feature Toggle Picker (Performance)", run = function() require("terminal_enhancement.core.features").pick() end },
      },
    },
    {
      title = "Terminal Navigation & Help",
      icon = "󰌌",
      hl = "SuperTermHelpSec5",
      items = {
        { key = "<Esc><Esc> / <C-h/j/k/l>", desc = "Exit Terminal Mode / Seamless Window Navigation" },
        { key = "<Esc><Esc><Esc> / <C-q> / q", desc = "Hide / Close Terminal Window Without Killing Job" },
        { key = "gf / <CR> / <C-LeftMouse>", desc = "Smart Jump to File:Line or URL from Terminal Output" },
        { key = "<leader>t? / :TermHelp", desc = "Open This Colorful Cheatsheet Anywhere", run = function() M.open() end },
      },
    },
  }

  local lines = {}
  local hl_ops = {}
  local first_action_row = nil
  M._line_actions = {}

  local icon = "󰆍"
  local header = "  " .. icon .. "  SuperTerminal (Terminal Enhancement) Interactive Cheatsheet"
  table.insert(lines, header)
  table.insert(hl_ops, { kind = "header", row0 = #lines - 1, icon_end = 2 + #icon, len = #header })

  local rule = "  " .. string.rep("═", 78)
  table.insert(lines, rule)
  table.insert(hl_ops, { kind = "rule", row0 = #lines - 1, len = #rule })

  local key_col_w = 32
  local bullet = "•"
  local prefix = "    " .. bullet .. " "

  for _, sec in ipairs(sections) do
    table.insert(lines, "")
    local sec_line = string.format("  ▸ %s  %s", sec.icon, sec.title)
    table.insert(lines, sec_line)
    table.insert(hl_ops, { kind = "section", row0 = #lines - 1, hl = sec.hl, len = #sec_line })

    for _, item in ipairs(sec.items) do
      local pad = string.rep(" ", math.max(0, key_col_w - #item.key))
      local row_line = prefix .. item.key .. pad .. "  " .. item.desc
      table.insert(lines, row_line)
      local row1 = #lines
      if item.run then
        M._line_actions[row1] = item.run
        if not first_action_row then first_action_row = row1 end
      end
      table.insert(hl_ops, {
        kind = "item",
        row0 = row1 - 1,
        sec_hl = sec.hl,
        bullet_start = 4,
        bullet_end = 4 + #bullet,
        key_start = #prefix,
        key = item.key,
        desc_start = #prefix + #item.key + #pad + 2,
        desc = item.desc,
      })
    end
  end

  table.insert(lines, "")
  local bot_rule = "  " .. string.rep("─", 78)
  table.insert(lines, bot_rule)
  table.insert(hl_ops, { kind = "rule", row0 = #lines - 1, len = #bot_rule })

  local footer = "  <CR> Execute Selected Action  │  j/k Navigate  │  q / ? / <Esc> Close"
  table.insert(lines, footer)
  table.insert(hl_ops, { kind = "footer", row0 = #lines - 1, line = footer })

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "super_terminal_help"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  for _, op in ipairs(hl_ops) do
    if op.kind == "header" then
      add_hl(buf, op.row0, 2, op.icon_end, "SuperTermHelpIcon")
      add_hl(buf, op.row0, op.icon_end, op.len, "SuperTermHelpTitle")
    elseif op.kind == "rule" then
      add_hl(buf, op.row0, 2, op.len, "SuperTermHelpRule")
    elseif op.kind == "section" then
      add_hl(buf, op.row0, 2, op.len, op.hl)
    elseif op.kind == "item" then
      add_hl(buf, op.row0, op.bullet_start, op.bullet_end, op.sec_hl)
      highlight_key(buf, op.row0, op.key_start, op.key)
      highlight_desc(buf, op.row0, op.desc_start, op.desc)
    elseif op.kind == "footer" then
      add_hl(buf, op.row0, 2, #op.line, "SuperTermHelpFooterText")
      for _, pat in ipairs({ "<CR>", "j/k", " q ", " ? ", "<Esc>" }) do
        local s, e = op.line:find(pat, 1, true)
        if s then
          local trim = (pat == " q " or pat == " ? ")
          add_hl(buf, op.row0, trim and s or (s - 1), trim and (e - 1) or e, "SuperTermHelpFooterKey")
        end
      end
      local pos = 1
      while true do
        local s, e = op.line:find("│", pos, true)
        if not s then break end
        add_hl(buf, op.row0, s - 1, e, "SuperTermHelpRule")
        pos = e + 1
      end
    end
  end

  vim.bo[buf].modifiable = false
  M._buf = buf

  local cols = vim.o.columns
  local rows = vim.o.lines - vim.o.cmdheight
  local width = math.min(98, math.max(86, math.floor(cols * 0.80)))
  local height = math.min(#lines + 1, math.max(18, math.floor(rows * 0.86)))

  M._win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((rows - height) / 2),
    col = math.floor((cols - width) / 2),
    style = "minimal",
    border = (config.options.float_opts and config.options.float_opts.border) or "rounded",
    title = " 󰆍 SuperTerminal Help & Cheatsheet ",
    title_pos = "center",
  })
  vim.wo[M._win].cursorline = true

  if first_action_row then
    pcall(vim.api.nvim_win_set_cursor, M._win, { first_action_row, 0 })
  end

  local mopts = { buffer = buf, silent = true, nowait = true }
  vim.keymap.set("n", "q", M.close, mopts)
  vim.keymap.set("n", "?", M.close, mopts)
  vim.keymap.set("n", "<Esc>", M.close, mopts)
  vim.keymap.set("n", "<CR>", function()
    local row = vim.api.nvim_win_get_cursor(M._win)[1]
    local fn = M._line_actions[row]
    if fn then
      M.close()
      pcall(fn)
    end
  end, mopts)

  return M._win
end

function M.toggle()
  if M._win and vim.api.nvim_win_is_valid(M._win) then
    M.close()
    return nil
  end
  return M.open()
end

return M
