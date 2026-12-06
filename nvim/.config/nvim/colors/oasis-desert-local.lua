local oasis = require("oasis")

local function desert_highlights()
  -- 直接读取内置主题，不额外触发 ColorScheme 事件。
  local ansi = vim.g.terminal_ansi_colors
  vim.cmd.source(vim.env.VIMRUNTIME .. "/colors/desert.vim")
  vim.g.terminal_ansi_colors = ansi

  local groups = {}
  local syntax_and_split = [[
    Comment Constant String Character Number Boolean Float Identifier Function
    Statement Conditional Repeat Label Operator Keyword Exception
    PreProc Include Define Macro PreCondit Type StorageClass Structure Typedef
    Special SpecialChar Tag Delimiter SpecialComment Debug Underlined Ignore Error Todo
    VertSplit WinSeparator
  ]]
  for name in syntax_and_split:gmatch("%S+") do
    groups[name] = vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  for name in pairs(vim.api.nvim_get_hl(0, {})) do
    if name:sub(1, 1) == "@" then
      groups[name] = vim.api.nvim_get_hl(0, { name = name, link = false })
    end
  end
  return groups
end

-- 原版 Desert 只有暗色版本。浅色模式沿用 Oasis 的配色。
local groups = vim.o.background == "dark" and desert_highlights()
oasis.apply("oasis_desert")
vim.g.colors_name = "oasis-desert-local"

if groups then
  for name in pairs(vim.api.nvim_get_hl(0, {})) do
    if name:sub(1, 1) == "@" and not groups[name] then
      -- Desert 未定义的 Tree-sitter / LSP 高亮按原版规则继承。
      local parent = name:match("^(.*)%.[^.]+$")
      groups[name] = parent and { link = parent } or {}
    end
  end
  for name, hl in pairs(groups) do
    vim.api.nvim_set_hl(0, name, hl)
  end
end
