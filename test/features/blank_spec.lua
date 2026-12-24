local assert = require("luassert")
local api = vim.api
-- Neovim 0.9 on the stable CI runner calls this vim.loop.
vim.uv = vim.uv or vim.loop
local Blank = require("hlchunk.mods.blank")
local Scope = require("hlchunk.utils.scope")

describe("blank indentation", function()
    local buf, mod

    before_each(function()
        buf = api.nvim_create_buf(false, false)
        vim.bo[buf].tabstop = 8
        api.nvim_buf_set_lines(buf, 0, -1, false, { "      code()", "\ttab()", "end" })
        mod = Blank({ chars = { "·", "-" }, style = { "#112233", "#445566" } }, { shiftwidth = 4, leftcol = 0 })
        mod:setHl()
    end)

    after_each(function()
        api.nvim_buf_delete(buf, { force = true })
    end)

    local function marks(row)
        mod:render(Scope(buf, row, row), { lazy = false })
        local result = {}
        for _, mark in ipairs(api.nvim_buf_get_extmarks(buf, mod.meta.ns_id, 0, -1, { details = true })) do
            local opts = mark[4]
            result[opts.virt_text_win_col] = opts.virt_text[1]
        end
        return result
    end

    it("clips the last level before code and expands tabs by screen width", function()
        assert.same({ [0] = { "····", "HLBlank1" }, [4] = { "--", "HLBlank2" } }, marks(0))
        assert.same({ [0] = { "····", "HLBlank1" }, [4] = { "----", "HLBlank2" } }, marks(1))
        assert.same({}, marks(2))
    end)

    it("keeps the original level when scrolling into an indent", function()
        mod.meta.leftcol = 2
        assert.same({ [0] = { "··", "HLBlank1" }, [2] = { "--", "HLBlank2" } }, marks(0))
        mod.meta.leftcol = 5
        assert.same({ [0] = { "-", "HLBlank2" } }, marks(0))
        mod.meta.leftcol = 6
        assert.same({}, marks(0))
    end)
end)
