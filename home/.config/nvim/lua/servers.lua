local capabilities = require('cmp_nvim_lsp').default_capabilities()
capabilities.textDocument.completion.completionItem.snippetSupport = false

vim.lsp.config('rust_analyzer', {
  cmd = { 'rust-analyzer' },
  filetypes = { 'rust' },
  root_markers = { 'rust-project.json', 'Cargo.toml', '.git' },
  capabilities = capabilities,
})
vim.lsp.config('hls', {
  settings = { haskell = { plugin = { stan = { globalOn = false } } } },
  cmd = { 'haskell-language-server-wrapper', '--lsp' },
  filetypes = { 'haskell', 'lhaskell' },
  root_dir = function(buf, on_dir)
    on_dir(vim.fs.root(buf, { 'hie.yaml', 'stack.yaml', 'cabal.project', 'package.yaml',
      function(name) return name:match('%.cabal$') ~= nil end, '.git' }))
  end,
  capabilities = capabilities,
})
vim.lsp.enable({ 'rust_analyzer', 'hls' })
