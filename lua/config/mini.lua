-- ---------- mini.nvim modules ----------
require("mini.icons").setup()
require("mini.pick").setup()
require("mini.extra").setup()
require("mini.visits").setup()

require("mini.files").setup({
  mappings = {
    close = "q",
    go_in = "l",
    go_in_plus = "<CR>",
    go_out = "h",
    go_out_plus = "H",
    mark_goto = "'",
    mark_set = "m",
    reset = "<BS>",
    reveal_cwd = "@",
    show_help = "g?",
    synchronize = "=",
    trim_left = "<",
    trim_right = ">",
  },
  options = {
    -- Safer than permanent deletion. Deleted entries go to mini.files trash.
    permanent_delete = false,

    -- Let mini.files replace netrw for directory buffers.
    use_as_default_explorer = true,

    -- LSP-aware create/delete/rename support.
    lsp_timeout = 1000,
  },
  windows = {
    preview = true,
    width_focus = 35,
    width_nofocus = 20,
    width_preview = 50,
  },
})

require("mini.bufremove").setup()
require("mini.tabline").setup()
require("mini.git").setup()

require("mini.diff").setup({
  view = {
    style = "sign",
  },
  options = {
    wrap_goto = true,
  },
})

require("mini.ai").setup()
require("mini.surround").setup()
local MiniPairs = require("mini.pairs")
MiniPairs.setup()
require("mini.comment").setup()
require("mini.bracketed").setup()

require("mini.snippets").setup({
  mappings = {
    -- Disable global snippet expansion key.
    -- mini.completion will still use mini.snippets for LSP snippet insertion.
    expand = "",
  },
})

local MiniCompletion = require("mini.completion")

-- ---------- Astro frontmatter completion filtering ----------
local function in_astro_frontmatter()
  if vim.bo.filetype ~= "astro" then
    return false
  end

  local row = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)

  -- Astro frontmatter only counts when it starts at the top.
  if vim.trim(lines[1] or "") ~= "---" then
    return false
  end

  local close_line = nil

  for i = 2, #lines do
    if vim.trim(lines[i]) == "---" then
      close_line = i
      break
    end
  end

  -- Opening fence exists, closing fence not typed yet.
  if close_line == nil then
    return row > 1
  end

  -- Cursor is between the opening and closing --- fences.
  return row > 1 and row < close_line
end

local function process_lsp_items(items, base)
  -- Hide Emmet completions inside Astro's server-side TypeScript frontmatter.
  if in_astro_frontmatter() then
    items = vim.tbl_filter(function(item)
      local client = item.client_id and vim.lsp.get_client_by_id(item.client_id)
      local name = client and client.name or ""

      return not name:lower():find("emmet")
    end, items)
  end

  -- Filter noisy Text items and put snippets below normal LSP items.
  return MiniCompletion.default_process_items(items, base, {
    kind_priority = {
      Text = -1,
      Snippet = 99,
    },
  })
end

MiniCompletion.setup({
  lsp_completion = {
    source_func = "omnifunc",
    auto_setup = false,
    process_items = process_lsp_items,
  },
})

-- ---------- Completion ergonomics ----------
local map = vim.keymap.set

map("i", "<Tab>", [[pumvisible() ? "\<C-n>" : "\<Tab>"]], { expr = true, desc = "Completion next item" })
map("i", "<S-Tab>", [[pumvisible() ? "\<C-p>" : "\<S-Tab>"]], { expr = true, desc = "Completion previous item" })

_G.ahmad_cr_action = function()
  if vim.fn.complete_info()["selected"] ~= -1 then
    return "\25" -- <C-y>
  end

  return MiniPairs.cr()
end

map("i", "<CR>", "v:lua.ahmad_cr_action()", { expr = true, desc = "Confirm completion or newline" })
