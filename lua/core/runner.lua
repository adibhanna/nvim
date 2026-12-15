-- Resolve the project from the calling buffer before switching windows.
local M = {}

function M.root(marker)
  return vim.fs.root(0, marker) or vim.fn.getcwd()
end

function M.terminal(cmd, cwd)
  vim.cmd.new()
  vim.fn.jobstart(cmd, { term = true, cwd = cwd })
end

function M.output(result)
  return vim.trim((result.stderr or "") .. "\n" .. (result.stdout or ""))
end

-- Go and Cargo's short diagnostics use file:line:column: message.
function M.quickfix(cmd, cwd, result)
  local items = {}
  for line in vim.gsplit(M.output(result), "\n", { plain = true }) do
    if cmd[1] == "go" and cmd[2] == "vet" then
      line = line:gsub("^vet:%s+", "")
    end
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
        M.quickfix(cmd, cwd, result)
      end
      opts.on_exit(result)
    end)
  )
end

return M
