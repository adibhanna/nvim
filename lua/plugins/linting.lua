-- Linting: nvim-lint configuration
return {
  "mfussenegger/nvim-lint",
  event = { "BufReadPre", "BufNewFile" },
  config = function()
    local lint = require("lint")
    local api = vim.api

    -- Pass the file name so Luacheck can resolve per-file settings on stdin.
    local luacheck = lint.linters.luacheck
    luacheck.cmd = vim.env.LUACHECK_BIN or luacheck.cmd
    luacheck.args = {
      "--formatter",
      "plain",
      "--codes",
      "--ranges",
      "--filename",
      function()
        return vim.api.nvim_buf_get_name(0)
      end,
      "-",
    }

    lint.linters_by_ft = {
      go = { "golangcilint" },
      javascript = { "eslint_d" },
      typescript = { "eslint_d" },
      javascriptreact = { "eslint_d" },
      typescriptreact = { "eslint_d" },
      vue = { "eslint_d" },
      svelte = { "eslint_d" },
      html = { "htmlhint" },
      css = { "stylelint" },
      scss = { "stylelint" },
      less = { "stylelint" },
      lua = { "luacheck" },
      python = { "ruff", "mypy" },
      sh = { "shellcheck" },
      bash = { "shellcheck" },
      zsh = { "shellcheck" },
      fish = { "fish" },
      php = { "phpstan" },
      blade = { "phpstan" },
      ruby = { "rubocop" },
      eruby = { "erb_lint" },
      rust = { "clippy" },
      yaml = { "yamllint" },
      json = { "jsonlint" },
      markdown = { "markdownlint" },
      dockerfile = { "hadolint" },
      terraform = { "tflint", "tfsec" },
      tf = { "tflint", "tfsec" },
      sql = { "sqlfluff" },
      proto = { "buf_lint" },
      make = { "checkmake" },
      c = { "cppcheck", "cpplint" },
      cpp = { "cppcheck", "cpplint" },
    }

    local group = api.nvim_create_augroup("nvim_lint", { clear = true })
    local timers = {}

    local function cancel(buf)
      if timers[buf] then
        vim.fn.timer_stop(timers[buf])
        timers[buf] = nil
      end
    end

    local function configured()
      return lint.linters_by_ft[vim.bo.filetype] or {}
    end

    local function available(linter)
      local cmd = type(linter.cmd) == "function" and linter.cmd() or linter.cmd
      return vim.fn.executable(cmd) == 1
    end

    -- Both advertise stdin but read named files or scan the project from disk.
    local on_disk = { shellcheck = true, tfsec = true }

    local function run(buf, editing)
      if not api.nvim_buf_is_loaded(buf) or vim.b[buf].lint_enabled == false then
        return
      end
      if vim.bo[buf].buftype ~= "" or not lint.linters_by_ft[vim.bo[buf].filetype] then
        return
      end
      if api.nvim_buf_get_offset(buf, api.nvim_buf_line_count(buf)) > 1024 * 1024 then
        return
      end

      api.nvim_buf_call(buf, function()
        lint.try_lint(nil, {
          filter = function(linter)
            return (not editing or (linter.stdin and not on_disk[linter.name]))
              and available(linter)
          end,
        })
      end)
    end

    api.nvim_create_autocmd(
      { "BufReadPost", "BufWritePost", "BufUnload", "TextChanged", "TextChangedI" },
      {
        group = group,
        callback = function(args)
          local buf = args.buf
          cancel(buf)
          if args.event == "BufUnload" or vim.b[buf].lint_enabled == false then
            return
          end
          if args.event == "BufReadPost" or args.event == "BufWritePost" then
            run(buf, false)
          elseif lint.linters_by_ft[vim.bo[buf].filetype] then
            timers[buf] = vim.fn.timer_start(750, function()
              timers[buf] = nil
              run(buf, true)
            end)
          end
        end,
      }
    )

    api.nvim_create_user_command("LintInfo", function()
      local running = lint.get_running(0)
      local lines = {
        "Filetype: " .. vim.bo.filetype,
        "Auto-lint: " .. (vim.b.lint_enabled == false and "disabled" or "enabled"),
        "Running: " .. (#running > 0 and table.concat(running, ", ") or "none"),
      }
      for _, name in ipairs(configured()) do
        local linter = lint.linters[name]
        if type(linter) == "function" then
          linter = linter()
        end
        table.insert(lines, name .. (linter and available(linter) and " installed" or " missing"))
      end
      print(table.concat(lines, "\n"))
    end, { desc = "Show linting information" })

    api.nvim_create_user_command("LintToggle", function()
      cancel(api.nvim_get_current_buf())
      vim.b.lint_enabled = vim.b.lint_enabled == false
      vim.notify("Auto-lint " .. (vim.b.lint_enabled and "enabled" or "disabled"))
    end, { desc = "Toggle automatic linting for this buffer" })

    vim.keymap.set("n", "<leader>ll", function()
      cancel(api.nvim_get_current_buf())
      if #configured() == 0 then
        vim.notify("No linters configured", vim.log.levels.WARN)
      else
        lint.try_lint()
      end
    end, { desc = "Lint" })
    vim.keymap.set("n", "<leader>lI", "<cmd>LintInfo<cr>", { desc = "Lint Info" })
    vim.keymap.set("n", "<leader>lL", "<cmd>LintToggle<cr>", { desc = "Toggle Auto-Lint" })
    vim.keymap.set("n", "<leader>lC", function()
      cancel(api.nvim_get_current_buf())
      for _, name in ipairs(configured()) do
        vim.diagnostic.reset(lint.get_namespace(name), 0)
      end
    end, { desc = "Clear Lint" })
  end,
}
