vim.opt.completeopt = { 'menu', 'menuone', 'noselect', 'noinsert', 'popup' }
vim.opt.complete = { '.' }
vim.opt.autocomplete = true
vim.opt.autocompletedelay = 160
vim.opt.shortmess:append('c')
vim.opt.updatetime = 300

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'lua',
  callback = function()
    vim.opt_local.complete = { 'o', '.' }
  end,
})

-- HLS only supplies resolve data for in-scope names. For auto-import
-- candidates, query the installed package without loading a source file.
local types = {}
local function haskell_info(event)
  local selected = vim.v.event.completed_item
  local lsp = vim.tbl_get(selected, 'user_data', 'nvim', 'lsp')
  if not lsp then return end
  local item = lsp.completion_item
  local docs = item.documentation
  if not (item.detail or ''):match('^from ') then return end
  local index = vim.fn.complete_info({ 'selected' }).selected
  local function current()
    if vim.api.nvim_get_current_buf() ~= event.buf then return false end
    local info = vim.fn.complete_info({ 'selected', 'completed' })
    return info.selected == index and info.completed.word == selected.word
      and info.completed.info == selected.info
  end
  local function show(signature, documentation)
    if not current() then return end
    documentation = documentation or docs
    if type(documentation) == 'table' then documentation = documentation.value end
    local text = '```haskell\n' .. signature .. '\n```\n' .. (documentation or '')
    vim.api.nvim__complete_set(index, { info = text })
  end

  vim.defer_fn(function()
    if not current() then return end
    if item.data then
      local client = vim.lsp.get_client_by_id(lsp.client_id)
      if not client then return end
      client:request('completionItem/resolve', item, function(_, result)
        if not result or not result.detail then return end
        local signature = result.detail:match('^(:: .+)')
        if signature then
          show(item.label .. ' ' .. signature:gsub('\nfrom .+$', ''), result.documentation)
        end
      end, event.buf)
      return
    end

    local mod = item.detail:match("^from ([%u][%w_%.']*)$")
    if not mod or not item.label:match("^[%a_][%w_']*$") then return end
    local name = mod .. '.' .. item.label
    if types[name] then return show(types[name]) end
    if vim.fn.executable('ghc') == 0 then return end
    vim.system({ 'ghc', '-ignore-dot-ghci', '-e', ':type ' .. name },
      { text = true, timeout = 4000 }, vim.schedule_wrap(function(result)
        if result.code == 0 then
          types[name] = vim.trim(result.stdout)
          show(types[name])
        end
      end))
  end, 100)
end

local hls_group = vim.api.nvim_create_augroup('HaskellCompletion', {})
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method('textDocument/completion', event.buf) then
      local provider = client.server_capabilities.completionProvider
      if client.name == 'hls' then
        provider.resolveProvider = false
        vim.api.nvim_clear_autocmds({ group = hls_group, buf = event.buf })
        vim.api.nvim_create_autocmd('CompleteChanged', {
          group = hls_group, buf = event.buf, callback = haskell_info,
        })
      end
      vim.bo[event.buf].complete = 'o,.'
      vim.lsp.completion.enable(true, client.id, event.buf, { commit_characters = false })
    end
  end,
})

local function menu_key(key, action)
  vim.keymap.set('i', key, function()
    if vim.fn.pumvisible() == 0 then return key end
    return action
  end, { expr = true })
end

menu_key('<Tab>', '<Down>')
menu_key('<S-Tab>', '<Up>')
vim.keymap.set('i', '<CR>', function()
  if vim.fn.pumvisible() == 0 then return '<CR>' end
  return vim.fn.complete_info({ 'selected' }).selected == -1 and '<C-n><C-y>' or '<C-y>'
end, { expr = true })
vim.keymap.set('i', '<C-Space>', function()
  return vim.bo.omnifunc ~= '' and '<C-x><C-o>' or '<C-n>'
end, { expr = true })
