-- ════════════════════════════════════════════════════════════════════════════
-- Zig Tools - Custom commands for Zig development
-- ════════════════════════════════════════════════════════════════════════════

local runner = require("core.runner")
local notify = vim.notify

local function root()
    return runner.root("build.zig")
end

-- ════════════════════════════════════════════════════════════════════════════
-- Build & Run
-- ════════════════════════════════════════════════════════════════════════════

-- ZigBuild: zig build
vim.api.nvim_buf_create_user_command(0, "ZigBuild", function(opts)
    local args = opts.args ~= "" and opts.args or ""
    local cmd_str = "zig build " .. args
    runner.terminal(cmd_str, root())
end, { nargs = "?", desc = "zig build" })

-- ZigBuildRelease: zig build -Doptimize=ReleaseFast
vim.api.nvim_buf_create_user_command(0, "ZigBuildRelease", function()
    runner.terminal("zig build -Doptimize=ReleaseFast", root())
end, { desc = "zig build -Doptimize=ReleaseFast" })

-- ZigBuildSafe: zig build -Doptimize=ReleaseSafe
vim.api.nvim_buf_create_user_command(0, "ZigBuildSafe", function()
    runner.terminal("zig build -Doptimize=ReleaseSafe", root())
end, { desc = "zig build -Doptimize=ReleaseSafe" })

-- ZigRun: zig build run
vim.api.nvim_buf_create_user_command(0, "ZigRun", function(opts)
    local args = opts.args ~= "" and " -- " .. opts.args or ""
    local cmd_str = "zig build run" .. args
    runner.terminal(cmd_str, root())
end, { nargs = "?", desc = "zig build run" })

-- ZigRunFile: zig run <current file>
vim.api.nvim_buf_create_user_command(0, "ZigRunFile", function(opts)
    local filepath = vim.api.nvim_buf_get_name(0)
    if filepath == "" then
        notify("Buffer has no file path", vim.log.levels.ERROR)
        return
    end
    local args = opts.args ~= "" and " -- " .. opts.args or ""
    local cmd_str = "zig run " .. vim.fn.shellescape(filepath) .. args
    runner.terminal(cmd_str, root())
end, { nargs = "?", desc = "zig run <current file>" })

-- ════════════════════════════════════════════════════════════════════════════
-- Testing
-- ════════════════════════════════════════════════════════════════════════════

-- ZigTest: zig build test
vim.api.nvim_buf_create_user_command(0, "ZigTest", function(opts)
    local args = opts.args ~= "" and opts.args or ""
    local cmd_str = "zig build test " .. args
    runner.terminal(cmd_str, root())
end, { nargs = "?", desc = "zig build test" })

-- ZigTestFile: zig test <current file>
vim.api.nvim_buf_create_user_command(0, "ZigTestFile", function()
    local filepath = vim.api.nvim_buf_get_name(0)
    if filepath == "" then
        notify("Buffer has no file path", vim.log.levels.ERROR)
        return
    end
    runner.terminal({ "zig", "test", filepath }, root())
end, { desc = "zig test <current file>" })

-- ZigTestFilter: zig build test with filter
vim.api.nvim_buf_create_user_command(0, "ZigTestFilter", function(opts)
    if opts.args == "" then
        notify("Usage: ZigTestFilter <test_name>", vim.log.levels.WARN)
        return
    end
    local cmd_str = "zig build test -- --test-filter " .. opts.args
    runner.terminal(cmd_str, root())
end, { nargs = 1, desc = "zig build test with filter" })

-- ════════════════════════════════════════════════════════════════════════════
-- Code Quality
-- ════════════════════════════════════════════════════════════════════════════

-- ZigFmt: zig fmt
vim.api.nvim_buf_create_user_command(0, "ZigFmt", function()
    local filepath = vim.api.nvim_buf_get_name(0)
    if filepath == "" then
        notify("Buffer has no file path", vim.log.levels.ERROR)
        return
    end
    notify("Running: zig fmt")
    runner.run({ "zig", "fmt", filepath }, {
        on_exit = function(result)
            if result.code == 0 then
                vim.cmd("checktime")
                notify("zig fmt: completed")
            else
                notify("zig fmt failed:\n" .. (result.stderr or result.stdout), vim.log.levels.ERROR)
            end
        end,
    })
end, { desc = "zig fmt <current file>" })

-- ZigFmtAll: zig fmt on all .zig files
vim.api.nvim_buf_create_user_command(0, "ZigFmtAll", function()
    notify("Running: zig fmt on project")
    runner.run({ "zig", "fmt", "." }, {
        cwd = root(),
        on_exit = function(result)
            if result.code == 0 then
                vim.cmd("checktime")
                notify("zig fmt: completed")
            else
                notify("zig fmt failed:\n" .. (result.stderr or result.stdout), vim.log.levels.ERROR)
            end
        end,
    })
end, { desc = "zig fmt on project" })

-- ZigFmtCheck: zig fmt --check
vim.api.nvim_buf_create_user_command(0, "ZigFmtCheck", function()
    local filepath = vim.api.nvim_buf_get_name(0)
    if filepath == "" then
        notify("Buffer has no file path", vim.log.levels.ERROR)
        return
    end
    notify("Running: zig fmt --check")
    runner.run({ "zig", "fmt", "--check", filepath }, {
        on_exit = function(result)
            if result.code == 0 then
                notify("zig fmt --check: OK")
            else
                notify("zig fmt --check: formatting needed", vim.log.levels.WARN)
            end
        end,
    })
end, { desc = "zig fmt --check" })

-- ════════════════════════════════════════════════════════════════════════════
-- Project Management
-- ════════════════════════════════════════════════════════════════════════════

-- ZigInit: zig init
vim.api.nvim_buf_create_user_command(0, "ZigInit", function()
    notify("Running: zig init")
    runner.run({ "zig", "init" }, {
        on_exit = function(result)
            if result.code == 0 then
                notify("zig init: completed")
                vim.cmd("checktime")
            else
                notify("zig init failed:\n" .. (result.stderr or result.stdout), vim.log.levels.ERROR)
            end
        end,
    })
end, { desc = "zig init" })

-- ZigFetch: zig fetch (for build.zig.zon dependencies)
vim.api.nvim_buf_create_user_command(0, "ZigFetch", function(opts)
    if opts.args == "" then
        notify("Usage: ZigFetch <url>", vim.log.levels.WARN)
        return
    end
    notify("Running: zig fetch " .. opts.args)
    runner.run({ "zig", "fetch", opts.args }, {
        cwd = root(),
        on_exit = function(result)
            if result.code == 0 then
                local hash = result.stdout:gsub("%s+", "")
                notify("Hash: " .. hash)
                -- Copy to clipboard
                vim.fn.setreg("+", hash)
                notify("Hash copied to clipboard")
            else
                notify("zig fetch failed:\n" .. (result.stderr or result.stdout), vim.log.levels.ERROR)
            end
        end,
    })
end, { nargs = 1, desc = "zig fetch <url>" })

-- ════════════════════════════════════════════════════════════════════════════
-- Documentation & Help
-- ════════════════════════════════════════════════════════════════════════════

-- ZigDoc: open Zig documentation
vim.api.nvim_buf_create_user_command(0, "ZigDoc", function(opts)
    local query = opts.args ~= "" and opts.args or ""
    local url = "https://ziglang.org/documentation/master/"
    if query ~= "" then
        url = "https://ziglang.org/documentation/master/#" .. query
    end
    local open_cmd = vim.fn.has("mac") == 1 and "open" or "xdg-open"
    vim.fn.system({ open_cmd, url })
    notify("Opening: " .. url)
end, { nargs = "?", desc = "Open Zig documentation" })

-- ZigStdDoc: open Zig std lib documentation
vim.api.nvim_buf_create_user_command(0, "ZigStdDoc", function(opts)
    local query = opts.args ~= "" and opts.args or ""
    local url = "https://ziglang.org/documentation/master/std/"
    if query ~= "" then
        url = url .. "#" .. query
    end
    local open_cmd = vim.fn.has("mac") == 1 and "open" or "xdg-open"
    vim.fn.system({ open_cmd, url })
    notify("Opening: " .. url)
end, { nargs = "?", desc = "Open Zig std lib documentation" })

-- ZigHelp: zig help
vim.api.nvim_buf_create_user_command(0, "ZigHelp", function(opts)
    local args = opts.args ~= "" and opts.args or ""
    local cmd_str = "zig help " .. args
    runner.terminal(cmd_str, root())
end, { nargs = "?", desc = "zig help" })

-- ZigVersion: zig version
vim.api.nvim_buf_create_user_command(0, "ZigVersion", function()
    runner.run({ "zig", "version" }, {
        on_exit = function(result)
            if result.code == 0 then
                notify("Zig version: " .. result.stdout:gsub("%s+", ""))
            else
                notify("Failed to get version", vim.log.levels.ERROR)
            end
        end,
    })
end, { desc = "zig version" })

-- ════════════════════════════════════════════════════════════════════════════
-- Compilation & Analysis
-- ════════════════════════════════════════════════════════════════════════════

-- ZigAst: show AST of current file
vim.api.nvim_buf_create_user_command(0, "ZigAst", function()
    local filepath = vim.api.nvim_buf_get_name(0)
    if filepath == "" then
        notify("Buffer has no file path", vim.log.levels.ERROR)
        return
    end
    runner.terminal({ "zig", "ast-check", filepath }, root())
end, { desc = "zig ast-check <current file>" })

-- ZigTranslateC: translate C header to Zig
vim.api.nvim_buf_create_user_command(0, "ZigTranslateC", function(opts)
    if opts.args == "" then
        notify("Usage: ZigTranslateC <header.h>", vim.log.levels.WARN)
        return
    end
    local cmd_str = "zig translate-c " .. opts.args
    runner.terminal(cmd_str, root())
end, { nargs = 1, desc = "zig translate-c <header>" })

-- ════════════════════════════════════════════════════════════════════════════
-- Build Steps
-- ════════════════════════════════════════════════════════════════════════════

-- ZigBuildSteps: show available build steps
vim.api.nvim_buf_create_user_command(0, "ZigBuildSteps", function()
    runner.terminal("zig build --help", root())
end, { desc = "Show available build steps" })

-- ZigBuildStep: run specific build step
vim.api.nvim_buf_create_user_command(0, "ZigBuildStep", function(opts)
    if opts.args == "" then
        notify("Usage: ZigBuildStep <step>", vim.log.levels.WARN)
        return
    end
    local cmd_str = "zig build " .. opts.args
    runner.terminal(cmd_str, root())
end, { nargs = 1, desc = "zig build <step>" })

-- ════════════════════════════════════════════════════════════════════════════
-- Navigation
-- ════════════════════════════════════════════════════════════════════════════

-- ZigAlt: switch to/from test file
vim.api.nvim_buf_create_user_command(0, "ZigAlt", function()
    local filepath = vim.api.nvim_buf_get_name(0)
    local filename = vim.fn.fnamemodify(filepath, ":t:r")
    local dir = vim.fn.fnamemodify(filepath, ":h")

    -- Check if we're in a test file
    if filename:match("_test$") or filename == "test" then
        -- Try to find the source file
        local source = filepath:gsub("_test%.zig$", ".zig")
        if source == filepath then
            source = dir .. "/main.zig"
        end
        if vim.fn.filereadable(source) == 1 then
            vim.cmd.edit(vim.fn.fnameescape(source))
        else
            notify("Source file not found", vim.log.levels.WARN)
        end
    else
        -- Try to find the test file
        local test_file = filepath:gsub("%.zig$", "_test.zig")
        local test_dir = dir .. "/test.zig"
        if vim.fn.filereadable(test_file) == 1 then
            vim.cmd.edit(vim.fn.fnameescape(test_file))
        elseif vim.fn.filereadable(test_dir) == 1 then
            vim.cmd.edit(vim.fn.fnameescape(test_dir))
        else
            notify("Test file not found: " .. test_file, vim.log.levels.WARN)
        end
    end
end, { desc = "Switch between source and test file" })

-- ZigAltV: switch in vertical split
vim.api.nvim_buf_create_user_command(0, "ZigAltV", function()
    local filepath = vim.api.nvim_buf_get_name(0)
    local filename = vim.fn.fnamemodify(filepath, ":t:r")
    local dir = vim.fn.fnamemodify(filepath, ":h")

    if filename:match("_test$") or filename == "test" then
        local source = filepath:gsub("_test%.zig$", ".zig")
        if source == filepath then
            source = dir .. "/main.zig"
        end
        if vim.fn.filereadable(source) == 1 then
            vim.cmd.vsplit(vim.fn.fnameescape(source))
        else
            notify("Source file not found", vim.log.levels.WARN)
        end
    else
        local test_file = filepath:gsub("%.zig$", "_test.zig")
        if vim.fn.filereadable(test_file) == 1 then
            vim.cmd.vsplit(vim.fn.fnameescape(test_file))
        else
            notify("Test file not found: " .. test_file, vim.log.levels.WARN)
        end
    end
end, { desc = "Switch to alt file in vsplit" })
