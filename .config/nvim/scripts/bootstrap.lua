local lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json"

local function read_file(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

local function write_file(path, text)
    local file = assert(io.open(path, "wb"))
    assert(file:write(text))
    assert(file:close())
end

local function fail(err)
    io.stderr:write(tostring(err) .. "\n")
    vim.cmd.cquit(1)
end

local function git_head(dir)
    return vim.trim(vim.system({ "git", "-C", dir, "rev-parse", "HEAD" }, { text = true }):wait().stdout or "")
end

local function reset_lazy_lock_to(pinned_text)
    write_file(lockfile, pinned_text)
    require("lazy.manage.lock")._loaded = false
end

local function plugins_with_errors()
    return vim.iter(require("lazy").plugins())
        :filter(function(plugin) return require("lazy.core.plugin").has_errors(plugin) end)
        :map(function(plugin) return plugin.name end)
        :totable()
end

local function restore_plugins(pinned_text)
    local lazy = require("lazy")
    local startup_failures = plugins_with_errors()
    reset_lazy_lock_to(pinned_text)
    lazy.restore({ wait = true, show = false })
    local pinned = vim.json.decode(pinned_text)
    local unpinned = vim.iter(lazy.plugins())
        :filter(function(plugin)
            local lock = pinned[plugin.name]
            return not plugin._.installed or (lock ~= nil and git_head(plugin.dir) ~= lock.commit)
        end)
        :map(function(plugin) return plugin.name end)
        :totable()
    local broken = vim.list_extend(vim.list_extend(startup_failures, plugins_with_errors()), unpinned)
    if #broken > 0 then
        error("plugins failed or not at their lazy-lock.json commit: " .. table.concat(broken, ", "))
    end
end

local function install_servers(servers)
    require("lazy").load({ plugins = { "mason.nvim", "mason-lspconfig.nvim" } })
    local registry = require("mason-registry")
    local refreshed, refresh_err = registry.refresh()
    if not refreshed then
        error("Mason registry refresh failed: " .. tostring(refresh_err))
    end
    local to_package = require("mason-lspconfig").get_mappings().lspconfig_to_package
    local pending, failed = 0, {}
    vim.iter(servers)
        :map(function(server) return to_package[server] or error("no Mason package for " .. server) end)
        :filter(function(name) return not registry.is_installed(name) end)
        :each(function(name)
            pending = pending + 1
            registry.get_package(name):install({}, function(success, result)
                pending = pending - 1
                if not success then
                    table.insert(failed, name .. ": " .. tostring(result))
                end
            end)
        end)
    if not vim.wait(600000, function() return pending == 0 end, 200) then
        error("timed out installing LSP servers")
    end
    if #failed > 0 then
        error("LSP servers failed to install:\n" .. table.concat(failed, "\n"))
    end
end

local function install_parsers(parsers)
    if not require("nvim-treesitter").install(parsers):wait(600000) then
        error("treesitter parsers failed to install")
    end
    local installed = require("nvim-treesitter.config").get_installed("parsers")
    local missing = vim.iter(parsers)
        :filter(function(lang) return not vim.list_contains(installed, lang) end)
        :totable()
    if #missing > 0 then
        error("treesitter parsers not installed: " .. table.concat(missing, ", "))
    end
end

local read_ok, pinned_text = pcall(read_file, lockfile)
if not read_ok then
    fail(pinned_text)
    return
end

vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = function()
        local ok, err = pcall(function()
            local ensure = require("config.ensure_installed")
            restore_plugins(pinned_text)
            install_servers(ensure.servers)
            install_parsers(ensure.parsers)
        end)
        local kept, keep_err = pcall(write_file, lockfile, pinned_text)
        if not ok then
            fail(err)
        elseif not kept then
            fail(keep_err)
        else
            vim.cmd("qall!")
        end
    end,
})
