-- Run in a fresh headless Neovim with this config and its plugins loaded.
local api = vim.api
local function mapping(lhs, mode)
  return vim.fn.maparg(lhs, mode or "n", false, true)
end

local function check_config()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  local settings = require("mason-lspconfig.settings").current
  assert(vim.tbl_contains(settings.ensure_installed, "rust_analyzer"))
  assert(vim.tbl_contains(settings.ensure_installed, "ts_ls"))
  for _, name in ipairs(settings.ensure_installed) do
    assert(vim.lsp.is_enabled(name), name)
    assert(vim.lsp.config[name].cmd, name)
  end

  assert(mapping("H").rhs == "^" and mapping("L").rhs == "g_")
  assert(mapping(" gS").desc == "Stage Buffer" and mapping(" gz").desc == "Stash")
  assert(mapping("gr").lhs == nil and mapping("grr").desc == "References")
  assert(mapping("gra").lhs and mapping("grn").lhs)
  assert(mapping("sa").lhs == nil and mapping("gsa").lhs)
  api.nvim_exec_autocmds("LspAttach", { group = "UserLspConfig", buf = 0 })
  assert(mapping("<C-k>").desc == "Go Up")
  assert(mapping("<C-k>", "i").desc == "Signature Help")

  local appearance = require("auto-dark-mode").options
  appearance.set_light_mode()
  assert(vim.o.background == "light" and vim.g.colors_name == "gruvbox-material")
  appearance.set_dark_mode()
  assert(vim.o.background == "dark" and vim.g.colors_name == "gruvbox-material")

  local tabstop = vim.go.tabstop
  vim.cmd("runtime ftplugin/go.lua")
  assert(vim.bo.tabstop == 4 and vim.go.tabstop == tabstop)
  vim.cmd.edit(vim.fn.tempname() .. ".txt")
  assert(vim.wo.spell and not vim.go.spell)
  vim.cmd.enew()
  assert(not vim.wo.spell and vim.bo.tabstop == tabstop)
  assert(mapping(" gS").desc == "Stage Buffer" and mapping(" gz").desc == "Stash")

  local on_save = require("plugins.formatting").opts.format_on_save
  assert(on_save(0))
  mapping(" uf").callback()
  assert(not on_save(0))
  vim.cmd.enew()
  assert(on_save(0))
  mapping(" uF").callback()
  assert(not on_save(0))
  mapping(" uF").callback()
end

local function check_lint()
  local lint = require("lint")
  local calls = {}
  -- Exercise nvim-lint's normal filter and dispatch without spawning processes.
  lint.linters_by_ft.smoke = { "live", "disk" }
  lint.linters.live = {
    cmd = function()
      return vim.v.progpath
    end,
    stdin = true,
  }
  lint.linters.disk = { cmd = vim.v.progpath, stdin = false }
  lint.lint = function(linter)
    local buf = api.nvim_get_current_buf()
    calls[buf] = calls[buf] or {}
    calls[buf][linter.name] = (calls[buf][linter.name] or 0) + 1
  end
  local function fire(event)
    api.nvim_exec_autocmds(event, { group = "nvim_lint", buf = 0 })
  end
  local function new_buffer()
    api.nvim_set_current_buf(api.nvim_create_buf(true, false))
    vim.bo.filetype = "smoke"
    return api.nvim_get_current_buf()
  end
  local a = new_buffer()
  fire("TextChanged")
  vim.cmd.LintToggle()
  fire("BufWritePost")
  assert(vim.b.lint_enabled == false and calls[a] == nil)
  mapping(" ll").callback()
  assert(calls[a].disk == 1)
  vim.cmd.LintToggle()
  fire("BufWritePost")
  assert(calls[a].live == 2 and calls[a].disk == 2)
  fire("TextChanged")
  fire("TextChangedI")
  local b = new_buffer()
  fire("TextChanged")
  assert(vim.wait(2000, function()
    return calls[b] and calls[a].live == 3
  end))
  assert(calls[a].disk == 2 and calls[b].live == 1 and not calls[b].disk)

  local ns = lint.get_namespace("live")
  local other = api.nvim_create_namespace("other")
  local sample = { { lnum = 0, col = 0, message = "example" } }
  vim.diagnostic.set(ns, a, sample)
  vim.diagnostic.set(ns, b, sample)
  vim.diagnostic.set(other, b, sample)
  mapping(" lC").callback()
  assert(#vim.diagnostic.get(b, { namespace = ns }) == 0)
  assert(#vim.diagnostic.get(a, { namespace = ns }) == 1)
  assert(#vim.diagnostic.get(b, { namespace = other }) == 1)
end

local ok, err = xpcall(function()
  check_config()
  check_lint()
end, debug.traceback)
if not ok then
  print(err)
  vim.cmd("cquit 1")
end
print("Neovim smoke tests passed")
vim.cmd("qa!")
