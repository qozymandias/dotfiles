-- gunt's own nvim has g:gunt set, and gunt maps <leader>gg there to return to it.
local gunt_keys = vim.g.gunt and {} or {
    { "<leader>gg", function() Snacks.terminal("gunt", { win = { style = "float" } }) end, desc = "gunt" },
}

return {
    {
        "qozymandias/snacks.nvim",
        branch = "tab-aware-pickers",
        priority = 1000,
        lazy = false,
        opts = {
            bigfile     = { enabled = true },
            dashboard   = { enabled = true },
            explorer    = { enabled = true, replace_netrw = false },
            indent      = { enabled = false },
            input       = { enabled = true },
            lazygit     = { enabled = true },
            notifier    = { enabled = true, timeout = 3000 },
            picker      = {
                enabled = true,
                sources = {
                    explorer = {
                        layout = { layout = { width = 32 } },
                        hidden = true,
                        win = {
                            list = {
                                wo = { winfixwidth = true },
                                keys = {
                                    ["<Esc>"] = { "focus_main", mode = { "n", "i" } },
                                },
                            },
                            input = {
                                keys = {
                                    ["<Esc>"] = { "focus_main", mode = { "n", "i" } },
                                },
                            },
                        },
                    },
                },
            },
            quickfile   = { enabled = true },
            scope       = { enabled = false },
            scroll      = { enabled = false },
            statuscolumn = { enabled = true },
            words       = { enabled = true },
        },
        keys = vim.list_extend(gunt_keys, {
            { "<leader>nn", function() Snacks.notifier.show_history() end, desc = "Notification history" },
            { "<leader>un", function() Snacks.notifier.hide() end, desc = "Dismiss notifications" },
            { "<leader>fe", function() Snacks.explorer({ focus = false }) end, desc = "File explorer" },
            { "<leader>fE", function() Snacks.explorer.reveal({ focus = false }) end, desc = "Reveal current file in explorer" },
            {
                "<leader>e",
                function()
                    local explorer = Snacks.picker.get({ source = "explorer" })[1]
                    if not explorer then return Snacks.explorer() end
                    if explorer:is_focused() then
                        vim.api.nvim_set_current_win(explorer.main)
                    else
                        explorer:focus("list")
                    end
                end,
                desc = "Toggle focus file explorer",
            },
        }),
        init = function()
            vim.env.LG_CONFIG_FILE = vim.fn.stdpath("config") .. "/lazygit.yml"

            -- One explorer per tab. The fork shows a picker on the tab it was opened from, so opening it inside
            -- that tab's window is enough, even for tabs created in one batch (`nvim -p`, telescope <C-t>).
            local function open_explorer(tab)
                if not vim.api.nvim_tabpage_is_valid(tab) then return end
                vim.api.nvim_win_call(vim.api.nvim_tabpage_get_win(tab), function()
                    if not Snacks.picker.get({ source = "explorer" })[1] then
                        Snacks.explorer({ focus = false })
                    end
                end)
            end

            vim.api.nvim_create_autocmd("VimEnter", {
                callback = function()
                    if vim.fn.argc() == 0 then return end
                    vim.schedule(function()
                        vim.iter(vim.api.nvim_list_tabpages()):each(open_explorer)
                    end)
                end,
            })

            -- gunt's nvim reaches VimEnter before any file is open, then fires GuntEdit each time gunt opens one.
            vim.api.nvim_create_autocmd("User", {
                pattern = "GuntEdit",
                callback = function()
                    local tab = vim.api.nvim_get_current_tabpage()
                    vim.schedule(function() open_explorer(tab) end)
                end,
            })

            vim.api.nvim_create_autocmd("TabNew", {
                callback = function()
                    -- Capture the tab now: TabNew events fired in one batch all run their scheduled callback after
                    -- the batch, when the current tab is the last one.
                    local tab = vim.api.nvim_get_current_tabpage()
                    vim.schedule(function() open_explorer(tab) end)
                end,
            })
        end,
    },
}
