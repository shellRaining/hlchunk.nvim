local assert = require("luassert")
local api = vim.api
local hlchunk = require("hlchunk")

describe("chunk textobject", function()
    local buf, previous

    local function setup(textobject)
        hlchunk.setup({ chunk = { enable = true, use_treesitter = false, textobject = textobject } })
    end

    local function mapping(mode, key)
        return vim.fn.maparg(key or "ic", mode, false, true)
    end

    before_each(function()
        previous = api.nvim_get_current_buf()
        buf = api.nvim_create_buf(true, false)
        vim.bo[buf].swapfile = false
        api.nvim_set_current_buf(buf)
        vim.bo[buf].filetype = "cpp"
        api.nvim_buf_set_lines(buf, 0, -1, false, { "head", "{", "  work();", "}", "tail" })
        api.nvim_win_set_cursor(0, { 3, 2 })
    end)

    after_each(function()
        vim.cmd("DisableHLChunk")
        api.nvim_set_current_buf(previous)
        api.nvim_buf_delete(buf, { force = true })
    end)

    it("supports the string form in an already loaded buffer", function()
        setup("ic")
        assert.equals(1, mapping("x").buffer)
        assert.equals(1, mapping("o").buffer)
        vim.cmd('silent normal "ayic')
        assert.same({ "{", "  work();", "}" }, vim.fn.getreg("a", 1, true))
        vim.bo[buf].filetype = "help"
        assert.is_nil(mapping("o").callback)
        vim.bo[buf].filetype = "cpp"
        assert.equals(1, mapping("o").buffer)
    end)

    it("keeps user mappings made before and after setup", function()
        vim.keymap.set("x", "ic", "iw", { buffer = buf })
        setup({ keymap = "ic", desc = "inner chunk" })
        assert.equals("iw", mapping("x").rhs)
        assert.equals("inner chunk", mapping("o").desc)
        vim.keymap.set("o", "ic", "ip", { buffer = buf })
        vim.cmd("DisableHLChunk")
        assert.equals("iw", mapping("x").rhs)
        assert.equals("ip", mapping("o").rhs)
    end)

    it("updates the key on setup and restores it on re-enable", function()
        setup("ic")
        setup({ keymap = "ac" })
        assert.is_nil(mapping("x").callback)
        assert.equals(1, mapping("x", "ac").buffer)
        vim.cmd("DisableHLChunk")
        assert.is_nil(mapping("x", "ac").callback)
        vim.cmd("EnableHLChunk")
        assert.equals(1, mapping("o", "ac").buffer)
    end)
end)
