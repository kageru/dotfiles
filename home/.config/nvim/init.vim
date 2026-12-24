filetype on
filetype plugin on
autocmd BufNewFile,BufRead *.vpy setfiletype python
set hidden

set number
set showmatch

set hlsearch
set ignorecase
set smartcase
set incsearch

set autoindent
set cindent
set expandtab
set shiftwidth=2
set smartindent
set smarttab
set softtabstop=2
set relativenumber
set laststatus=2
set statusline=%f\ %m%r%=%y\ \ %l:%c\ \ %p%%

set undolevels=1000
set backspace=indent,eol,start

lua require('plugins')
set background=dark
set termguicolors
colorscheme monokai_pro
syntax on

let g:netrw_liststyle = 3
let g:netrw_banner = 0
let g:netrw_browse_split = 4
let g:netrw_winsize = 15
nmap <F2> :Vexplore<Return>

nnoremap <C-J> <C-W>j
nnoremap <C-K> <C-W>k
nnoremap <C-L> <C-W>l
nnoremap <C-H> <C-W>h

set splitbelow
set splitright

nmap <C-G> :Files<CR>
imap <C-G> <Esc>:Files<CR>
nmap <S-L> :BLines<CR>
nmap <C-F> :Lines<CR>
nmap <C-B> :Buffers<CR>
imap <C-B> <Esc>:Buffers<CR>

lua require('completion')
lua require('servers')
lua require('nvim-treesitter').install { 'rust', 'haskell', 'kotlin' }
autocmd FileType kotlin lua if vim.treesitter.language.add("kotlin") then vim.treesitter.start() end

set signcolumn=yes
autocmd CursorHold * lua vim.diagnostic.open_float(nil, { focusable = false })

lua << EOF_LUA
vim.keymap.set('n', '<leader>/', function()
  vim.ui.input({ prompt = 'Ripgrep: ' }, function(pattern)
    if not pattern then return end
    if pattern == '' then pattern = vim.fn.expand('<cword>') end
    if pattern == '' then return end

    local result = vim.system({ 'rg', '--vimgrep', '--smart-case', '--', pattern, '.' },
      { text = true }):wait()
    if result.code > 1 then
      vim.notify(result.stderr, vim.log.levels.ERROR)
      return
    end
    vim.fn.setqflist({}, ' ', {
      title = 'Ripgrep: ' .. pattern,
      lines = vim.split(result.stdout, '\n', { trimempty = true }),
      efm = '%f:%l:%c:%m',
    })
    vim.cmd.cwindow()
    if result.code == 1 then vim.notify('No matches') end
  end)
end, { desc = 'Search working directory with ripgrep' })

vim.keymap.set('n', '<Esc>', function()
  local ns = vim.api.nvim_create_namespace('nvim.multicursor')
  vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
end, { desc = 'Clear multicursors' })

vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(event)
    for _, map in ipairs(vim.api.nvim_buf_get_keymap(event.buf, 'n')) do
      if map.lhs == 'K' and map.desc == 'vim.lsp.buf.hover()' then
        vim.keymap.del('n', 'K', { buffer = event.buf })
      end
    end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'rust', 'haskell' },
  callback = function(event)
    local opts = { buffer = event.buf, silent = true }
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
  end,
})
EOF_LUA
