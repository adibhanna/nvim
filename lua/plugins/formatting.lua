-- Formatting: Conform.nvim configuration
return {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
        {
            "<leader>cf",
            function()
                require("conform").format({ async = true }, function(err, did_edit)
                    if not err and did_edit then
                        vim.notify("Formatted", vim.log.levels.INFO)
                    end
                end)
            end,
            mode = { "n", "v" },
            desc = "Format",
        },
    },
    opts = {
        formatters_by_ft = {
            -- Go
            go = { "goimports", "gofmt" },

            -- Lua
            lua = { "stylua" },

            -- Web technologies
            javascript = { "prettier" },
            typescript = { "prettier" },
            javascriptreact = { "prettier" },
            typescriptreact = { "prettier" },
            json = { "prettier" },
            jsonc = { "prettier" },
            yaml = { "prettier" },
            markdown = { "prettier" },
            html = { "prettier" },
            css = { "prettier" },
            scss = { "prettier" },

            -- Python
            python = { "isort", "black" },

            -- PHP/Laravel
            php = { "pint" },

            -- Shell
            sh = { "shfmt" },
            bash = { "shfmt" },

            -- Other
            rust = { "rustfmt" },
            zig = { "zigfmt" },
        },
        default_format_opts = {
            lsp_format = "fallback",
        },
        format_on_save = function(buf)
            if not vim.g.disable_autoformat and not vim.b[buf].disable_autoformat then
                return { timeout_ms = 500 }
            end
        end,
    },
    init = function()
        local function toggle(scope, name)
            scope.disable_autoformat = not scope.disable_autoformat
            local state = scope.disable_autoformat and "disabled" or "enabled"
            vim.notify("Format on save " .. state .. " (" .. name .. ")")
        end
        vim.keymap.set("n", "<leader>uf", function()
            toggle(vim.b, "buffer")
        end, { desc = "Toggle Format on Save (Buffer)" })
        vim.keymap.set("n", "<leader>uF", function()
            toggle(vim.g, "global")
        end, { desc = "Toggle Format on Save (Global)" })
        vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
    end,
}
