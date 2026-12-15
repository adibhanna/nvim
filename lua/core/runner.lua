-- Resolve the project from the calling buffer before switching windows.
local M = {}

function M.root(marker)
  return vim.fs.root(0, marker) or vim.fn.getcwd()
end

function M.terminal(cmd, cwd)
  vim.cmd.new()
  vim.fn.jobstart(cmd, { term = true, cwd = cwd })
end

-- Go and Cargo's short diagnostics use file:line:column: message.
local function quickfix(cmd, cwd, result)
  local items = {}
  local output = (result.stderr or "") .. "\n" .. (result.stdout or "")
  for line in vim.gsplit(output, "\n", { plain = true }) do
    local path, row, col, msg = line:match("^(.-):(%d+):(%d+):%s*(.+)$")
    if path then
      table.insert(items, {
        filename = path:match("^/") and path or vim.fs.joinpath(cwd, path),
        lnum = tonumber(row),
        col = tonumber(col),
        text = msg,
      })
    end
  end
  if #items > 0 then
    vim.fn.setqflist({}, " ", { title = table.concat(cmd, " "), items = items })
  end
end

function M.run(cmd, opts)
  local cwd = opts.cwd or vim.fn.getcwd()
  vim.system(
    cmd,
    { text = true, cwd = cwd },
    vim.schedule_wrap(function(result)
      if opts.quickfix and result.code ~= 0 then
        quickfix(cmd, cwd, result)
      end
      opts.on_exit(result)
    end)
  )
end

return M
