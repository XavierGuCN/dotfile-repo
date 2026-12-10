return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "tokyonight-storm",
    },
  },
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "storm",
      on_highlights = function(hl, colors)
        if require("tokyonight").styles[vim.o.background] ~= "storm" then
          return
        end

        -- 避免选中 Tab 的背景与窗口数量的蓝色文字重合。
        hl.TabLineSel = { fg = colors.fg, bg = "#384152", bold = true }
        -- 用亮白色粗斜体标出 Bufferline 中的当前标签页。
        hl.BufferLineTabSelected = { fg = "#FFFFFF", bg = colors.bg, bold = true, italic = true }
      end,
    },
  },
  {
    "uhs-robert/oasis.nvim",
    lazy = true,
    opts = {},
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.globalstatus = false -- 每个分屏窗口各自显示状态栏
      opts.options.theme = function()
        if vim.g.colors_name == "oasis-desert" or vim.g.colors_name == "oasis-desert-local" then
          return "oasis_desert"
        end
        if vim.g.colors_name ~= "tokyonight-storm" then
          return "auto"
        end

        -- 仅在 Storm 下提高非当前窗口状态栏的对比度。
        local theme = vim.deepcopy(require("lualine.themes.tokyonight-storm"))
        theme.inactive = {
          a = { fg = "#E2E8F0", bg = "#384152" },
          b = { fg = "#E2E8F0", bg = "#384152" },
          c = { fg = "#E2E8F0", bg = "#384152" },
        }
        return theme
      end
      opts.inactive_sections = {
        lualine_c = { { "filename", path = 1 } }, -- 非当前窗口也显示相对路径
        lualine_x = { "location" },
      }
    end,
  },

  { "mihovilrak/scroll.nvim" },

  -- Bufferline Setting
  {
    "akinsho/bufferline.nvim",
    -- 启用 / 禁用 Bufferline
    enabled = true,
  },

  -- Treesitter Context (Sticky Scroll like VSCode)
  -- {
  --   "nvim-treesitter/nvim-treesitter-context",
  --   event = { "BufReadPost", "BufNewFile" },
  --   opts = {},
  -- },

}
