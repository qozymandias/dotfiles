return {
    {
        "Isrothy/neominimap.nvim",
        version = "v3.x.x",
        lazy = false,
        keys = {
            { "<leader>nt",  "<cmd>Neominimap Toggle<cr>",      desc = "Toggle global minimap" },
            { "<leader>nf",  "<cmd>Neominimap ToggleFocus<cr>", desc = "Switch focus on minimap" },
            { "<leader>no",  "<cmd>Neominimap Enable<cr>",      desc = "Enable global minimap" },
            { "<leader>nc",  "<cmd>Neominimap Disable<cr>",     desc = "Disable global minimap" },
            { "<leader>nr",  "<cmd>Neominimap Refresh<cr>",     desc = "Refresh global minimap" },
            { "<leader>nwt", "<cmd>Neominimap WinToggle<cr>",   desc = "Toggle minimap for current window" },
            { "<leader>nbt", "<cmd>Neominimap BufToggle<cr>",   desc = "Toggle minimap for current buffer" },
        },
        init = function()

            vim.g.neominimap = {
                auto_enable = true,
                diagnostic = {
                    enabled = true,
                    mode = "icon",
                },
                git = {
                    enabled = true,
                    mode = "icon",
                },
                search = {
                    enabled = true,
                    mode = "icon",
                },
                mark = {
                    enabled = true,
                    mode = "icon",
                },
                treesitter = {
                    enabled = true,
                },
                fold = {
                    enabled = true,
                },
                float = {
                    window_border = "none",
                },
                winopt = function(opt, _)
                    -- New windows inherit the current window's statuscolumn (snacks'), which widens the minimap gutter.
                    opt.statuscolumn = ""
                    opt.winblend = 100
                end,
                -- Replaces the default list, so it must repeat it (help, bigfile). Plugin UI buffers are already
                -- excluded by the default exclude_buftypes; these are the ones with buftype "".
                exclude_filetypes = {
                    "help",
                    "bigfile",
                    "git",
                    "gitcommit",
                },
            }
        end,
    },
}
