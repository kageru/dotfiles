vim.treesitter.start()

vim.keymap.set('n', '<C-A-L>', function()
  local file = vim.api.nvim_buf_get_name(0)
  local result = vim.system({ 'fourmolu', '--stdin-input-file', file }, {
    cwd = vim.fs.dirname(file),
    stdin = vim.api.nvim_buf_get_lines(0, 0, -1, false),
    text = true,
  }):wait()
  if result.code ~= 0 then
    vim.notify(result.stderr, vim.log.levels.ERROR)
    return
  end

  local view = vim.fn.winsaveview()
  local lines = vim.split(result.stdout:gsub('\n$', ''), '\n', { plain = true })
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.fn.winrestview(view)
end, { buffer = true, desc = 'Format with Fourmolu' })
