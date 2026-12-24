local BaseMod = require("hlchunk.mods.base_mod")
local LineNumConf = require("hlchunk.mods.line_num.line_num_conf")
local chunkHelper = require("hlchunk.utils.chunkHelper")
local class = require("hlchunk.utils.class")

local api = vim.api
local CHUNK_RANGE_RET = chunkHelper.CHUNK_RANGE_RET

---@class HlChunk.LineNumMetaInfo : HlChunk.MetaInfo

local constructor = function(self, conf, meta)
    local default_meta = {
        name = "line_num",
        augroup_name = "hlchunk_line_num",
        hl_base_name = "HLLineNum",
        ns_id = api.nvim_create_namespace("line_num"),
    }

    BaseMod.init(self, conf, meta)
    self.meta = vim.tbl_deep_extend("force", default_meta, meta or {})
    self.conf = LineNumConf(conf)
end

---@class HlChunk.LineNumMod : HlChunk.BaseMod
---@field conf HlChunk.LineNumConf
---@field meta HlChunk.LineNumMetaInfo
---@field render fun(self: HlChunk.LineNumMod, range: HlChunk.Scope, cursor_row?: integer)
---@overload fun(conf?: HlChunk.UserLineNumConf, meta?: HlChunk.MetaInfo): HlChunk.LineNumMod
local LineNumMod = class(BaseMod, constructor)

---@param range HlChunk.Scope
---@param cursor_row? integer 0-indexed; omitted on initial render
function LineNumMod:render(range, cursor_row)
    if not self:shouldRender(range.bufnr) then
        return
    end

    local skip_row
    if vim.wo.cursorline then
        local opt = vim.wo.cursorlineopt
        if opt == "both" or opt:find("number", 1, true) then
            -- Leave the current number to Neovim's CursorLineNr highlight.
            skip_row = cursor_row or (api.nvim_win_get_cursor(0)[1] - 1)
        end
    end
    local row_opts = {
        number_hl_group = self.meta.hl_name_list[1],
        priority = self.conf.priority,
    }
    for i = range.start, range.finish do
        if i ~= skip_row then
            api.nvim_buf_set_extmark(range.bufnr, self.meta.ns_id, i, 0, row_opts)
        end
    end
end

function LineNumMod:createAutocmd()
    BaseMod.createAutocmd(self)

    -- A buffer can become excluded after its line numbers have been highlighted.
    api.nvim_create_autocmd("FileType", {
        group = self.meta.augroup_name,
        callback = function(event)
            if not self:shouldRender(event.buf) then
                api.nvim_buf_clear_namespace(event.buf, self.meta.ns_id, 0, -1)
            end
        end,
    })

    local function refresh(event)
        local bufnr = event.buf
        if not self:shouldRender(bufnr) then
            return
        end
        local pos = api.nvim_win_get_cursor(0)
        local row = pos[1] - 1 -- cursor rows are 1-based, scope rows are 0-based
        local retcode, range = chunkHelper.get_chunk_range({
            pos = { bufnr = bufnr, row = row, col = pos[2] },
            use_treesitter = self.conf.use_treesitter,
        })
        self:clear({ bufnr = bufnr, start = 0, finish = api.nvim_buf_line_count(bufnr) - 1 })
        if retcode == CHUNK_RANGE_RET.OK then
            self:render(range, row)
        end
    end

    api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "WinEnter" }, {
        group = self.meta.augroup_name,
        callback = refresh,
    })
    api.nvim_create_autocmd("OptionSet", {
        group = self.meta.augroup_name,
        pattern = { "cursorline", "cursorlineopt" },
        callback = refresh,
    })
end

return LineNumMod
