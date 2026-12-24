vim.opt.completeopt = {'menuone', 'noselect', 'noinsert'}
vim.opt.shortmess = vim.opt.shortmess + { c = true}
vim.opt.updatetime = 300

-- Completion Plugin Setup
local cmp = require'cmp'
cmp.setup({
  mapping = {
    ['<C-p>'] = cmp.mapping.select_prev_item(),
    ['<C-n>'] = cmp.mapping.select_next_item(),
    -- Add tab support
    ['<S-Tab>'] = cmp.mapping.select_prev_item(),
    ['<Tab>'] = cmp.mapping.select_next_item(),
    ['<C-Space>'] = cmp.mapping.complete(),
    ['<CR>'] = cmp.mapping.confirm({
      behavior = cmp.ConfirmBehavior.Insert,
      select = true,
    })
  },
  -- Installed sources:
  sources = {
    {
      name = 'nvim_lsp',
      keyword_length = 1,
      entry_filter = function(entry)
        local item = entry:get_completion_item()
        return item.kind ~= vim.lsp.protocol.CompletionItemKind.Snippet
          and item.insertTextFormat ~= vim.lsp.protocol.InsertTextFormat.Snippet
      end,
    },
    { name = 'path' },                              -- file paths
    { name = 'nvim_lsp_signature_help' },            -- display function signatures with current parameter emphasized
    { name = 'nvim_lua', keyword_length = 1 },       -- complete neovim's Lua runtime API such vim.lsp.*
    { name = 'buffer', keyword_length = 1 },        -- source current buffer
  },
  window = {
      completion = cmp.config.window.bordered(),
      documentation = cmp.config.window.bordered(),
  },
  formatting = {
      fields = {'menu', 'abbr', 'kind'},
      format = function(entry, item)
          local menu_icon ={
              nvim_lsp = 'λ',
              buffer = 'Ω',
              path = '🖫',
          }
          item.menu = menu_icon[entry.source.name]
          return item
      end,
  },
})
