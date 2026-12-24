local function preview_image()
  local file = vim.api.nvim_buf_get_name(0)
  if file == '' or vim.fn.filereadable(file) == 0 then
    vim.notify('No readable file to preview', vim.log.levels.WARN)
    return
  end

  local ext = vim.fn.fnamemodify(file, ':e'):lower()
  if ext ~= 'svg' and not Snacks.image.supports_file(file) then
    Snacks.image.hover()
    return
  end

  Snacks.image.terminal.detect(function()
    local title = ' ' .. vim.fn.fnamemodify(file, ':t') .. ' '
    local img
    local shown = false
    local win = Snacks.win {
      title = title,
      border = 'rounded',
      show = false,
      enter = true,
      backdrop = false,
      bo = { modifiable = false, swapfile = false },
      wo = { winblend = 0 },
      keys = {
        q = 'close',
        ['<Esc>'] = 'close',
      },
      on_close = function()
        if img then img:close() end
      end,
    }
    win:open_buf()
    img = Snacks.image.placement.new(win.buf, file, {
      conceal = true,
      auto_resize = true,
      max_width = math.max(10, math.floor(vim.o.columns * 0.8)),
      max_height = math.max(5, math.floor(vim.o.lines * 0.8)),
      on_update_pre = function(p)
        if not shown then
          shown = true
          local loc = p:state().loc
          win.opts.width = math.max(loc.width, vim.fn.strdisplaywidth(title) + 2)
          win.opts.height = math.max(loc.height, 2)
          win:show()
        end
      end,
    })
  end)
end

return {
  'folke/snacks.nvim',
  priority = 1000,
  lazy = false,
  keys = {
    { '<leader>oi', preview_image, desc = '[O]pen [I]mage preview' },
  },
  ---@type snacks.Config
  opts = {
    image = {
      enabled = true,
      convert = {
        magick = {
          svg = { '-background', 'none', '-density', 384, '{src}[{page}]', '-scale', '1920x1080>', '-units', 'PixelsPerInch', '-density', 72 },
        },
      },
    },
  },
  config = function(_, opts)
    require('snacks').setup(opts)

    -- Workarounds for snacks.nvim bugs on standalone image buffers:
    -- 1. PR #2635: images stay hidden after switching away to another buffer and back.
    -- 2. M:progress() leaves the "convert loading ..." extmark behind in `ns` after conversion finishes.
    local placement = require 'snacks.image.placement'
    local orig_update = placement.update
    placement.update = function(self)
      if not self.opts.inline and self:ready() then
        if self.hidden and #self:wins() > 0 then self.hidden = false end
        if #self.eids == 0 then vim.api.nvim_buf_clear_namespace(self.buf, placement.ns, 0, -1) end
      end
      return orig_update(self)
    end
  end,
}
