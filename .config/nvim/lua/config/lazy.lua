-- Bootstrap lazy.nvim and load every spec file under lua/plugins/.

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
local lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json"

local function git_or_exit(args)
    local out = vim.fn.system(vim.list_extend({ "git" }, args))
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to install lazy.nvim:\n", "ErrorMsg" },
            { out, "WarningMsg" },
            { "\nPress any key to exit..." },
        }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
end

if not (vim.uv or vim.loop).fs_stat(lazypath) then
    git_or_exit({
        "clone",
        "--filter=blob:none",
        "--branch=stable",
        "https://github.com/folke/lazy.nvim.git",
        lazypath,
    })
    if (vim.uv or vim.loop).fs_stat(lockfile) then
        local locked = vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n"))["lazy.nvim"]
        if locked then
            git_or_exit({ "-C", lazypath, "checkout", "--quiet", locked.commit })
        end
    end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
    spec = { { import = "plugins" } },
    install = { colorscheme = { "NeoSolarized", "habamax" } },
    headless = { process = false },
    checker = { enabled = false },
    change_detection = { notify = false },
    performance = {
        rtp = {
            disabled_plugins = {
                "gzip",
                "tarPlugin",
                "tohtml",
                "tutor",
                "zipPlugin",
            },
        },
    },
})
