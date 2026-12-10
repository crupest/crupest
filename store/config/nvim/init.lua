vim.crupest = {}

local gh = function(x) return 'https://github.com/' .. x end

vim.api.nvim_create_autocmd('PackChanged', {
    callback = function(ev)
        local name, kind = ev.data.spec.name, ev.data.kind
        if name == 'telescope-fzf-native.nvim' and (kind == 'install' or kind == 'update') then
            vim.notify("Build telescope-fzf-native.nvim native module...", vim.log.levels.INFO)
            local r = vim.system({ 'cmake', '-S.', '-Bbuild', '-DCMAKE_BUILD_TYPE=Release' }, { cwd = ev.data.path })
                :wait()
            if r.code ~= 0 then
                vim.notify("Failed to build telescope-fzf-native.nvim native module! Configuration failed.",
                    vim.log.levels.ERROR)
            else
                r = vim.system({ 'cmake', '--build', 'build', '--config', 'Release', '--target', 'install' },
                    { cwd = ev.data.path }):wait()
                if r.code ~= 0 then
                    vim.notify("Failed to build telescope-fzf-native.nvim native module! Building failed.",
                        vim.log.levels.ERROR)
                else
                    vim.notify("Succeeded to build telescope-fzf-native.nvim native module!", vim.log.levels
                        .INFO)
                end
            end
        end

        if name == 'nvim-treesitter' and kind == 'update' then
            if not ev.data.active then
                vim.cmd.packadd('nvim-treesitter')
            end
            require('nvim-treesitter').update()
        end
    end
})

--- spellchecker: disable
vim.pack.add({
    {
        name = "catppuccin",
        src = gh("catppuccin/nvim"),
    },
    gh("neovim/nvim-lspconfig"),
    gh("nvim-treesitter/nvim-treesitter"),
    gh("nvim-tree/nvim-web-devicons"),
    gh("nvim-lua/plenary.nvim"),
    gh("MunifTanjim/nui.nvim"),
    {
        src = gh("nvim-neo-tree/neo-tree.nvim"),
        version = "v3.x",
    },
    gh("nvim-lualine/lualine.nvim"),
    gh("nvim-telescope/telescope.nvim"),
    gh("nvim-telescope/telescope-fzf-native.nvim"),
    gh("nvim-telescope/telescope-ui-select.nvim"),
    gh("lewis6991/gitsigns.nvim"),
    gh("sindrets/diffview.nvim"),
    gh("hrsh7th/nvim-cmp"),
    gh("hrsh7th/cmp-nvim-lsp"),
    gh("hrsh7th/cmp-buffer"),
    gh("hrsh7th/cmp-path"),
    gh("echasnovski/mini.bufremove"),
    gh("windwp/nvim-autopairs"),
    gh("mfussenegger/nvim-lint"),
    gh("akinsho/toggleterm.nvim"),
    gh("MeanderingProgrammer/render-markdown.nvim"),
    gh("lambdalisue/vim-suda"),
    gh("folke/sidekick.nvim"),
})
--- spellchecker: enable

vim.cmd([[
    if has('nvim') && executable('nvr')
        let $GIT_EDITOR = 'nvr -cc split --remote-wait'
    endif
]])

if vim.g.neovide or vim.env.ALACRITTY_WINDOW_ID or (vim.env.ALACRITTY_LOG and vim.fn.has("win32") ~= 0) then
    vim.opt.guifont = "Maple Mono";
    vim.g.neovide_normal_opacity = 0.95;
    vim.g.neovide_input_ime = false;
    vim.g.neovide_cursor_animate_in_insert_mode = false
    vim.g.neovide_scroll_animation_far_lines = 0
    vim.g.neovide_input_macos_option_key_is_meta = 'only_left'
    vim.cmd("colorscheme catppuccin-macchiato")
end

require("setup").setup()
