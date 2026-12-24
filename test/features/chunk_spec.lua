local assert = require("luassert")
-- The stable CI runner still has Neovim 0.9, where libuv is named vim.loop.
vim.uv = vim.uv or vim.loop
local Chunk = require("hlchunk.mods.chunk")
local Scope = require("hlchunk.utils.scope")
local api = vim.api

describe("chunk connectors", function()
    local bufnr

    before_each(function()
        bufnr = api.nvim_create_buf(false, false)
        vim.bo[bufnr].filetype = "cpp"
    end)

    after_each(function()
        api.nvim_buf_delete(bufnr, { force = true })
    end)

    local function render(top, bottom, sw, animated)
        api.nvim_buf_set_lines(bufnr, 0, -1, false, {
            "class A {",
            (" "):rep(top) .. "void f() {",
            "    call();",
            (" "):rep(bottom) .. "}",
            "};",
        })
        local mod = Chunk({ enable = true, duration = 10 }, { shiftwidth = sw, leftcol = 0 })
        mod:render(Scope(bufnr, 1, 3), { lazy = animated, error = false })
        if animated then
            assert.is_true(vim.wait(1000, function()
                return mod.meta.task.progress > #mod.meta.pre_virt_text_list
            end))
        end

        local cells = { {}, {}, {} }
        local marks = api.nvim_buf_get_extmarks(bufnr, mod.meta.ns_id, 0, -1, { details = true })
        for _, mark in ipairs(marks) do
            local row, opts = mark[2], mark[4]
            cells[row][opts.virt_text_win_col + 1] = opts.virt_text[1][1]
        end
        assert.equals(#mod.meta.pre_virt_text_list, #marks)
        return cells
    end

    it("keeps one-column connectors off the code during animation", function()
        assert.same({ { "╭" }, { "│" }, { "╰" } }, render(1, 1, 1, true))
    end)

    it("fits each connector to its own indentation without animation", function()
        assert.same({ { "╭" }, { "│" }, { "╰", "─", ">" } }, render(1, 3, 2, false))
        assert.same({ { "╭", "─" }, { "│" }, { "╰" } }, render(2, 1, 2, false))
    end)
end)
