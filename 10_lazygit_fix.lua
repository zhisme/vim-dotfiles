-- Fix for lazygit.nvim blank window issue
-- This is the working implementation - simple floating window with startinsert

-- Window holding the running lazygit, so bin/lazygit-open can close it
local lazygit_win = nil

-- Called over RPC by bin/lazygit-open when a file is opened from lazygit
_G.LazygitEdit = function(file, line)
  vim.schedule(function()
    if lazygit_win and vim.api.nvim_win_is_valid(lazygit_win) then
      vim.api.nvim_win_close(lazygit_win, true)
      lazygit_win = nil
    end
    vim.cmd('edit ' .. vim.fn.fnameescape(file))
    if line and line > 0 then
      vim.api.nvim_win_set_cursor(0, { line, 0 })
    end
  end)
  return ''
end

-- Create a global function that can be called from anywhere
_G.OpenLazyGit = function()
  if lazygit_win and vim.api.nvim_win_is_valid(lazygit_win) then
    vim.api.nvim_set_current_win(lazygit_win)
    vim.cmd('startinsert')
    return
  end

  -- Calculate window size
  local width = math.floor(vim.o.columns * 0.9)
  local height = math.floor(vim.o.lines * 0.9)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  -- Create buffer
  local buf = vim.api.nvim_create_buf(false, true)

  -- Create window
  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    width = width,
    height = height,
    row = row,
    col = col,
    style = 'minimal',
    border = 'rounded'
  })
  lazygit_win = win

  -- Start lazygit in the buffer
  local job_id = vim.fn.termopen('lazygit', {
    on_exit = function(job_id, exit_code, event_type)
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      if lazygit_win == win then
        lazygit_win = nil
      end
    end
  })

  if job_id > 0 then
    vim.api.nvim_create_autocmd('WinClosed', {
      pattern = tostring(win),
      once = true,
      callback = function()
        pcall(vim.fn.jobstop, job_id)
      end,
    })
    -- Enter insert mode immediately (this is the key!)
    vim.cmd('startinsert')
  else
    print("ERROR: Failed to start lazygit")
    vim.api.nvim_win_close(win, true)
  end
end
