local function show_macro_recording()
  local recording_register = vim.fn.reg_recording()
  if recording_register == "" then
    return ""
  else
    return "Recording @" .. recording_register .. " │"
  end
end

local function create_recording_autocmd()
  vim.api.nvim_create_autocmd("RecordingEnter", {
    callback = function()
      require("lualine").refresh({
        place = { "statusline" },
      })
    end,
  })

  vim.api.nvim_create_autocmd("RecordingLeave", {
    callback = function()
      -- This is going to seem really weird!
      -- Instead of just calling refresh we need to wait a moment because of the nature of
      -- `vim.fn.reg_recording`. If we tell lualine to refresh right now it actually will
      -- still show a recording occuring because `vim.fn.reg_recording` hasn't emptied yet.
      -- So what we need to do is wait a tiny amount of time (in this instance 50 ms) to
      -- ensure `vim.fn.reg_recording` is purged before asking lualine to refresh.
      local timer = vim.loop.new_timer()
      timer:start(
        50,
        0,
        vim.schedule_wrap(function()
          require("lualine").refresh({
            place = { "statusline" },
          })
        end)
      )
    end,
  })
end

vim.g.tpipeline_autoembed = 0

vim.pack.add({
  -- Neovim 0.13 rejects tpipeline's fillchar; switch back once this PR is merged:
  -- https://github.com/vimpostor/vim-tpipeline/pull/81
  {
    src = "https://github.com/tun43p/vim-tpipeline",
    version = "35df89424f25fbd32b6e2ff23b983cca553e14c6",
  },
  "https://github.com/nvim-lualine/lualine.nvim",
})

require("lualine").setup({
  options = {
    component_separators = { left = "|", right = "|" },
    section_separators = { left = "◗", right = "◖" },
  },
  sections = {
    lualine_a = { "filename" },
    lualine_b = { "branch", "diagnostics" },
    lualine_c = { "" },
    lualine_x = {
      {
        "macro-recording",
        fmt = show_macro_recording,
        color = "NonText",
      },
    },
    lualine_y = { "" },
    lualine_z = { "" },
  },
})

create_recording_autocmd()

-- https://github.com/vimpostor/vim-tpipeline/issues/53
if vim.env.TMUX then
  vim.api.nvim_create_autocmd({ "FocusGained", "ColorScheme" }, {
    callback = function()
      vim.defer_fn(function()
        vim.opt.laststatus = 0
      end, 100)
    end,
  })

  vim.o.laststatus = 0
end
