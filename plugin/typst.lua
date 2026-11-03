local host_capabilities = require("host_capabilities")

if not host_capabilities.has_executable("typst") then
  return
end

vim.pack.add({
  { src = "https://github.com/chomosuke/typst-preview.nvim", version = vim.version.range("1") },
})

local LOOPBACK_ADDRESS = "127.0.0.1"

---The preview server binds to one address for its whole lifetime,
---so a stale address after a network change silently kills the connection.
---@return string
local function resolve_preview_host()
  local has_graphical_session = vim.env.DISPLAY ~= nil or vim.env.WAYLAND_DISPLAY ~= nil
  if has_graphical_session then
    return LOOPBACK_ADDRESS
  end
  local route_to_internet = vim.fn.system({ "ip", "-4", "route", "get", "1.1.1.1" })
  return route_to_internet:match("src (%S+)") or LOOPBACK_ADDRESS
end

local function refresh_preview_host()
  require("typst-preview.config").opts.host = resolve_preview_host()
end

require("typst-preview").setup({
  dependencies_bin = { ["tinymist"] = "tinymist" },
  get_main_file = function(path)
    return require("utils.typst").get_main_typ(path) or path
  end,
  host = resolve_preview_host(),
})

vim.api.nvim_create_user_command("TypstSetMain", function()
  local path = vim.api.nvim_buf_get_name(0)
  if path == "" or not path:match("%.typ$") then
    vim.notify("Current buffer is not a .typ file", vim.log.levels.ERROR)
    return
  end
  require("utils.typst").set_main_typ(path)
  for _, client in ipairs(vim.lsp.get_clients({ name = "tinymist" })) do
    client:exec_cmd({ title = "pin", command = "tinymist.pinMain", arguments = { path } }, {})
  end
  vim.notify("Typst main set to: " .. vim.fn.fnamemodify(path, ":t"))
end, { desc = "Set current buffer as Typst main entry point" })

vim.api.nvim_create_autocmd("FileType", {
  pattern = "typst",
  callback = function()
    vim.opt_local.colorcolumn = "90,120"
  end,
})

vim.keymap.set("n", "<leader>pp", function()
  refresh_preview_host()
  vim.cmd.TypstPreviewToggle()
end, { desc = "Toggle preview" })
vim.keymap.set("n", "<leader>ps", "<cmd>TypstPreviewSyncCursor<cr>", { desc = "Sync preview to cursor" })
vim.keymap.set("n", "<leader>pf", "<cmd>TypstSetMain<cr>", { desc = "Set file as Typst main" })
