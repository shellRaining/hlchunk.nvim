local IndentMod = require("hlchunk.mods.indent")
local BlankConf = require("hlchunk.mods.blank.blank_conf")
local class = require("hlchunk.utils.class")

local api = vim.api
local fn = vim.fn

local constructor = function(self, conf, meta)
    local default_meta = {
        name = "blank",
        augroup_name = "hlchunk_blank",
        hl_base_name = "HLBlank",
        ns_id = api.nvim_create_namespace("blank"),
    }

    IndentMod.init(self, conf, vim.tbl_deep_extend("force", default_meta, meta or {}))
    self.conf = BlankConf(conf)
end

---@class HlChunk.BlankMod: HlChunk.IndentMod
---@overload fun(conf?: HlChunk.UserBlankConf, meta?: HlChunk.MetaInfo): HlChunk.BlankMod
local BlankMod = class(IndentMod, constructor)

---@param range HlChunk.Scope
---@return HlChunk.RenderInfo[]
function BlankMod:calcRenderInfo(range)
    local sw, leftcol = self.meta.shiftwidth, self.meta.leftcol
    local chars, styles = self.conf.chars, self.meta.hl_name_list
    local result = {}
    if sw <= 0 or #chars == 0 or #styles == 0 then
        return result
    end

    local widths = {}
    for i, char in ipairs(chars) do
        widths[i] = math.max(1, fn.strdisplaywidth(char))
    end

    for lnum = range.start, range.finish do
        local indent = self.indent_cache:get(range.bufnr, lnum) or 0

        -- Clip each level to the visible part of the indent, not the whole shiftwidth.
        local start = leftcol
        while start < indent do
            local level = math.floor(start / sw)
            local stop = math.min((level + 1) * sw, indent)
            local width = stop - start
            local idx = level % #chars + 1
            local size = widths[idx]
            local text = chars[idx]:rep(math.floor(width / size)) .. (" "):rep(width % size)
            result[#result + 1] = {
                lnum = lnum,
                virt_text_win_col = start - leftcol,
                virt_text = { { text, styles[level % #styles + 1] } },
                level = level + 1,
            }
            start = stop
        end
    end
    return result
end

return BlankMod
