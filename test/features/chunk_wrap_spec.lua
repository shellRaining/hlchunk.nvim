local assert = require("luassert")
local Chunk = require("hlchunk.mods.chunk")
local Scope = require("hlchunk.utils.scope")
local api = vim.api

describe("wrapped chunk guides", function()
    local buf, win, previous, mod

    before_each(function()
        previous = api.nvim_get_current_win()
        vim.cmd("topleft vnew")
        win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
        api.nvim_win_set_width(win, 32)
        vim.cmd(
            "setlocal wrap breakindent breakindentopt= showbreak= nonumber norelativenumber signcolumn=no foldcolumn=0"
        )
        vim.bo[buf].swapfile = false
        vim.bo[buf].filetype = "cpp"
        vim.bo[buf].shiftwidth = 4
        mod = Chunk({ enable = true, delay = 0, use_treesitter = false })
        mod:enable()
    end)

    after_each(function()
        mod:disable()
        api.nvim_set_current_win(previous)
        api.nvim_win_close(win, true)
        api.nvim_buf_delete(buf, { force = true })
    end)

    local function screen(row, col, window)
        vim.cmd("redraw!")
        local origin = vim.fn.win_screenpos(vim.fn.win_id2win(window or win))
        return vim.fn.screenstring(origin[1] + row - 1, origin[2] + col - 1)
    end

    it("extends only the middle guide and respects window option changes", function()
        local line = (" "):rep(4) .. ("x"):rep(28) .. "MIDDLE"
        api.nvim_buf_set_lines(buf, 0, -1, false, { line, line, line })
        mod:render(Scope(buf, 0, 2), { lazy = false })
        assert.equals(" ", screen(2, 1))
        assert.equals("│", screen(4, 1))
        assert.equals("M", screen(4, 5))
        assert.equals(" ", screen(6, 1))
        vim.wo[win].breakindent = false
        assert.equals("M", screen(4, 1))
        vim.wo[win].showbreak = ">>"
        assert.equals(">", screen(4, 1))
    end)

    it("does not cover text when a narrow split limits the continuation indent", function()
        local line = (" "):rep(16) .. ("x"):rep(12) .. "MIDDLE"
        api.nvim_buf_set_lines(buf, 0, -1, false, { "            {", line, "            }" })
        mod:render(Scope(buf, 0, 2), { lazy = false })
        assert.equals("│", screen(3, 9))
        api.nvim_win_set_width(win, 28)
        assert.equals("M", screen(3, 9))
    end)

    it("mirrors animated marks only in the split that has room", function()
        local line = (" "):rep(8) .. ("x"):rep(24) .. "MIDDLE"
        api.nvim_buf_set_lines(buf, 0, -1, false, { "    {", line, "    }" })
        vim.cmd("belowright split")
        local other = api.nvim_get_current_win()
        vim.wo[other].breakindent = false
        mod.conf.delay, mod.conf.duration = 1, 45
        mod:render(Scope(buf, 0, 2), { lazy = true, error = false })
        assert.equals(" ", screen(3, 1))
        assert.is_true(vim.wait(1000, function()
            return mod.meta.task.progress > #mod.meta.pre_virt_text_list
        end))
        assert.equals("│", screen(3, 1))
        assert.equals("M", screen(3, 9))
        assert.equals("M", screen(3, 1, other))
        assert.equals(9, #api.nvim_buf_get_extmarks(buf, mod.meta.ns_id, 0, -1, {}))
        api.nvim_win_close(other, true)
    end)
end)
