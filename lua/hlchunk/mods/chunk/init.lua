local BaseMod = require("hlchunk.mods.base_mod")
local ChunkConf = require("hlchunk.mods.chunk.chunk_conf")
local chunkHelper = require("hlchunk.utils.chunkHelper")
local LoopTask = require("hlchunk.utils.loopTask")
local debounce = require("hlchunk.utils.timer").debounce
local debounce_throttle = require("hlchunk.utils.timer").debounce_throttle
local Pos = require("hlchunk.utils.position")
local Scope = require("hlchunk.utils.scope")
local cFunc = require("hlchunk.utils.cFunc")

local class = require("hlchunk.utils.class")

local api = vim.api
local fn = vim.fn
local CHUNK_RANGE_RET = chunkHelper.CHUNK_RANGE_RET
local rangeFromTo = chunkHelper.rangeFromTo
local utf8Split = chunkHelper.utf8Split
local shallowCmp = chunkHelper.shallowCmp

---@class HlChunk.ChunkMetaInfo : HlChunk.MetaInfo
---@field task HlChunk.LoopTask | nil
---@field task_bufnr? integer
---@field large_files table<integer, boolean>
---@field pre_virt_text_list string[]
---@field pre_row_list number[]
---@field pre_virt_text_win_col_list number[]
---@field pre_is_error boolean
---@field wrap_ranges table<integer, HlChunk.Scope>

local constructor = function(self, conf, meta)
    local default_meta = {
        name = "chunk",
        augroup_name = "hlchunk_chunk",
        hl_base_name = "HLChunk",
        ns_id = api.nvim_create_namespace("chunk"),
        task = nil,
        large_files = {},
        shiftwidth = fn.shiftwidth(),
        leftcol = fn.winsaveview().leftcol,
        pre_virt_text_list = {},
        pre_row_list = {},
        pre_virt_text_win_col_list = {},
        pre_is_error = false,
        wrap_ranges = {},
    }

    BaseMod.init(self, conf, meta)
    self.meta = vim.tbl_deep_extend("force", default_meta, meta or {})
    self.conf = ChunkConf(conf)
end

---@class HlChunk.ChunkMod : HlChunk.BaseMod
---@field conf HlChunk.ChunkConf
---@field meta HlChunk.ChunkMetaInfo
---@field render fun(self: HlChunk.ChunkMod, range: HlChunk.Scope, opts?: {error: boolean, lazy: boolean})
---@overload fun(conf?: HlChunk.UserChunkConf, meta?: HlChunk.MetaInfo): HlChunk.ChunkMod
local ChunkMod = class(BaseMod, constructor)

function ChunkMod:enable()
    BaseMod.enable(self)
    self:render(Scope(0, 0, -1))
end

---@param bufnr integer
---@return boolean
function ChunkMod:shouldRender(bufnr)
    if not BaseMod.shouldRender(self, bufnr) then
        return false
    end

    -- Cache both outcomes: cursor events and textobject setup share the same check.
    bufnr = bufnr == 0 and api.nvim_get_current_buf() or bufnr
    local large = self.meta.large_files
    if large[bufnr] == nil then
        local path = api.nvim_buf_get_name(bufnr)
        local ok, size = pcall(fn.getfsize, path)
        large[bufnr] = ok and size >= self.conf.max_file_size
        if large[bufnr] then
            self:notify("[hlchunk.chunk] Skipping large file: " .. path, nil, { once = true })
        end
    end
    return not large[bufnr]
end

function ChunkMod:stopRender()
    if self.meta.task then
        self.meta.task:stop()
        self.meta.task = nil
        self.meta.task_bufnr = nil
    end
end

function ChunkMod:updatePreState(virt_text_list, row_list, virt_text_win_col_list, is_error)
    self.meta.pre_virt_text_list = virt_text_list
    self.meta.pre_row_list = row_list
    self.meta.pre_virt_text_win_col_list = virt_text_win_col_list
    self.meta.pre_is_error = is_error
end

---@param width number
---@param corner string
---@param line string
---@param arrow string
---@return string
local function connector(width, corner, line, arrow)
    if width == 1 then
        return corner
    end
    return corner .. line:rep(width - 2) .. arrow
end

function ChunkMod:get_chunk_data(range, virt_text_list, row_list, virt_text_win_col_list)
    -- enable() passes an empty range to clear the initial highlight.
    if range.finish < range.start then
        return
    end
    local glyphs = self.conf.chars
    local beg_blank_len = cFunc.get_indent(range.bufnr, range.start)
    local end_blank_len = cFunc.get_indent(range.bufnr, range.finish)
    local start_col
    if self.conf.straight then
        start_col = math.max(math.min(beg_blank_len, end_blank_len), 0)
    else
        start_col = math.max(math.min(beg_blank_len, end_blank_len) - self.meta.shiftwidth, 0)
    end

    if not self.conf.straight and beg_blank_len > 0 then
        local virt_text_len = beg_blank_len - start_col
        local beg_virt_text = connector(virt_text_len, glyphs.left_top, glyphs.horizontal_line, glyphs.left_arrow)
        local virt_text, virt_text_win_col = chunkHelper.calc(beg_virt_text, start_col, self.meta.leftcol)
        local char_list = fn.reverse(utf8Split(virt_text))
        vim.list_extend(virt_text_list, char_list)
        vim.list_extend(row_list, vim.fn["repeat"]({ range.start }, #char_list))
        vim.list_extend(virt_text_win_col_list, rangeFromTo(virt_text_win_col + #char_list - 1, virt_text_win_col, -1))
    end

    local mid_char_nums = range.finish - range.start - 1
    vim.list_extend(row_list, rangeFromTo((range.start + 1), (range.finish - 1)))
    vim.list_extend(virt_text_win_col_list, vim.fn["repeat"]({ start_col - self.meta.leftcol }, mid_char_nums))
    local mid = glyphs.vertical_line:rep(mid_char_nums)
    local chars
    if start_col - self.meta.leftcol < 0 then
        chars = vim.fn["repeat"]({ "" }, mid_char_nums)
    else
        chars = utf8Split(mid)
        -- when use click `<<` or `>>` to indent, we should make sure the line would not encounter the indent char
        for i = 1, mid_char_nums do
            local char = Pos.get_char_at_pos(Pos(range.bufnr, range.start + i, start_col), self.meta.shiftwidth)
            if not char:match("%s") and #char ~= 0 then
                chars[i] = ""
            end
        end
    end
    vim.list_extend(virt_text_list, chars)

    if not self.conf.straight and end_blank_len > 0 then
        local virt_text_len = end_blank_len - start_col
        local end_virt_text = connector(virt_text_len, glyphs.left_bottom, glyphs.horizontal_line, glyphs.right_arrow)
        local virt_text, virt_text_win_col = chunkHelper.calc(end_virt_text, start_col, self.meta.leftcol)
        local char_list = utf8Split(virt_text)
        vim.list_extend(virt_text_list, char_list)
        vim.list_extend(row_list, vim.fn["repeat"]({ range.finish }, virt_text_len))
        vim.list_extend(virt_text_win_col_list, rangeFromTo(virt_text_win_col, virt_text_win_col + virt_text_len - 1))
    end
end

function ChunkMod:render(range, opts)
    opts = opts or { error = false, lazy = false }
    if not self:shouldRender(range.bufnr) then
        return
    end

    local virt_text_list = {}
    local row_list = {}
    local virt_text_win_col_list = {}
    self:get_chunk_data(range, virt_text_list, row_list, virt_text_win_col_list)

    local bufnr = range.bufnr == 0 and api.nvim_get_current_buf() or range.bufnr
    if
        opts.lazy
        and self.meta.wrap_ranges[bufnr]
        and shallowCmp(virt_text_list, self.meta.pre_virt_text_list)
        and shallowCmp(row_list, self.meta.pre_row_list)
        and shallowCmp(virt_text_win_col_list, self.meta.pre_virt_text_win_col_list)
        and self.meta.pre_is_error == opts.error
    then
        return
    end

    self:stopRender()
    self:updatePreState(virt_text_list, row_list, virt_text_win_col_list, opts.error)
    self:clear(Scope(range.bufnr, 0, api.nvim_buf_line_count(range.bufnr)))
    self.meta.wrap_ranges[bufnr] = range.finish > range.start and range or nil

    local row_opts = {
        virt_text_pos = "overlay",
        hl_mode = "combine",
        priority = 100,
    }
    local text_hl = opts.error and "HLChunk2" or "HLChunk1"
    if self.conf.delay == 0 or opts.lazy == false then
        for i, vt in ipairs(virt_text_list) do
            row_opts.virt_text = { { vt, text_hl } }
            row_opts.virt_text_win_col = virt_text_win_col_list[i]
            local row = row_list[i]
            if row and api.nvim_buf_is_valid(range.bufnr) and api.nvim_buf_line_count(range.bufnr) > row then
                api.nvim_buf_set_extmark(range.bufnr, self.meta.ns_id, row, 0, row_opts)
            end
        end
    else
        self.meta.task_bufnr = bufnr
        self.meta.task = LoopTask(function(vt, row, vt_win_col)
            if self.meta.wrap_ranges[bufnr] ~= range then
                return
            end
            row_opts.virt_text = { { vt, text_hl } }
            row_opts.virt_text_win_col = vt_win_col
            if row and api.nvim_buf_is_valid(bufnr) and api.nvim_buf_line_count(bufnr) > row then
                api.nvim_buf_set_extmark(bufnr, self.meta.ns_id, row, 0, row_opts)
            end
        end, "linear", self.conf.duration, virt_text_list, row_list, virt_text_win_col_list)
        self.meta.task:start()
    end
end

-- A persistent repeat flag would also draw over text in other windows showing this buffer.
---@param win integer
---@param buf integer
---@param top integer
---@param bot integer
function ChunkMod:drawWrappedGuides(win, buf, top, bot)
    local range = self.meta.wrap_ranges[buf]
    if not range or top >= range.finish or bot <= range.start then
        return
    end
    local wo = vim.wo[win]
    if not wo.wrap or not wo.breakindent or wo.breakindentopt ~= "" or wo.showbreak ~= "" then
        return
    end
    if wo.list and not wo.listchars:find("tab:", 1, true) then
        return
    end

    local first = math.max(top, range.start + 1)
    local last = math.min(bot, range.finish - 1, api.nvim_buf_line_count(buf) - 1)
    if first > last then
        return
    end
    local height = api.nvim_win_text_height(win, { start_row = first, end_row = last })
    if height.all - height.fill <= last - first + 1 then
        return
    end

    -- With default 'breakindentopt', Neovim reserves at least 20 columns for text.
    local info = fn.getwininfo(win)[1]
    local limit = info.width - info.textoff - 20
    local glyph = self.conf.chars.vertical_line
    if limit <= 0 or api.nvim_strwidth(glyph) ~= 1 then
        return
    end

    -- Only mirror visible, already drawn marks, never the corners or pending animation steps.
    local ns = self.meta.ns_id
    for _, mark in ipairs(api.nvim_buf_get_extmarks(buf, ns, { first, 0 }, { last, -1 }, { details = true })) do
        local row, opts = mark[2], mark[4]
        local col = opts.virt_text_win_col
        local text = opts.virt_text and opts.virt_text[1]
        if col and col < limit and text and text[1] == glyph and col < cFunc.get_indent(buf, row) then
            api.nvim_buf_set_extmark(buf, ns, row, 0, {
                ephemeral = true,
                virt_text = opts.virt_text,
                virt_text_win_col = col,
                virt_text_repeat_linebreak = true,
                hl_mode = "combine",
                priority = opts.priority,
            })
        end
    end
end

function ChunkMod:createAutocmd()
    BaseMod.createAutocmd(self)
    api.nvim_set_decoration_provider(self.meta.ns_id, {
        on_win = function(_, win, buf, top, bot)
            self:drawWrappedGuides(win, buf, top, bot)
        end,
    })
    api.nvim_create_autocmd("BufWipeout", {
        group = self.meta.augroup_name,
        callback = function(event)
            self.meta.wrap_ranges[event.buf] = nil
            self.meta.large_files[event.buf] = nil
        end,
    })
    local render_cb = function(event, opts)
        local bufnr = event.buf
        -- A delayed callback may run after a buffer switch or a write.
        if api.nvim_get_current_buf() ~= bufnr or not self:shouldRender(bufnr) then
            return
        end
        local winid = api.nvim_get_current_win()
        local pos = api.nvim_win_get_cursor(winid)

        local ret_code, range = chunkHelper.get_chunk_range({
            pos = Pos(bufnr, pos[1] - 1, pos[2]),
            use_treesitter = self.conf.use_treesitter,
        })
        api.nvim_win_call(winid, function()
            self.meta.shiftwidth = cFunc.get_sw(bufnr)
            self.meta.leftcol = fn.winsaveview().leftcol
        end)
        if ret_code == CHUNK_RANGE_RET.OK then
            self:render(range, { error = false, lazy = opts.lazy })
        elseif ret_code == CHUNK_RANGE_RET.NO_CHUNK then
            self:updatePreState({}, {}, {}, false)
            self.meta.wrap_ranges[bufnr] = nil
            if self.meta ~= nil and self.meta.task ~= nil then
                self.meta.task:stop()
            end
            self:clear(Scope(bufnr, 0, api.nvim_buf_line_count(bufnr)))
        elseif ret_code == CHUNK_RANGE_RET.CHUNK_ERR then
            self:render(range, { error = self.conf.error_sign, lazy = opts.lazy })
        elseif ret_code == CHUNK_RANGE_RET.NO_TS then
            self:notify("[hlchunk.chunk]: no parser for " .. vim.bo[bufnr].ft, nil, { once = true })
        end
    end
    local db_render_cb = debounce(render_cb, self.conf.delay, false)
    local db_render_cb_imm = debounce_throttle(render_cb, self.conf.delay)
    local db_render_cb_with_pre_hook = function(event, opts)
        opts = opts or { lazy = false }
        local bufnr = event.buf
        if not self:shouldRender(bufnr) then
            return
        end
        if opts.lazy then
            db_render_cb(event, opts)
        else
            db_render_cb_imm(event, opts)
        end
    end
    api.nvim_create_autocmd({ "CursorMovedI", "CursorMoved" }, {
        group = self.meta.augroup_name,
        callback = function(e)
            db_render_cb_with_pre_hook(e, { lazy = true })
        end,
    })
    api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, {
        group = self.meta.augroup_name,
        callback = function(e)
            db_render_cb_with_pre_hook(e, { lazy = false })
        end,
    })
    local sync_textobject = self:setupTextobject()
    api.nvim_create_autocmd({ "BufReadPost", "BufWinEnter", "BufWritePost", "BufFilePost" }, {
        group = self.meta.augroup_name,
        callback = function(event)
            local bufnr = event.buf
            local was_large = self.meta.large_files[bufnr]
            self.meta.large_files[bufnr] = nil
            if not self:shouldRender(bufnr) then
                if self.meta.task_bufnr == bufnr then
                    self:stopRender()
                end
                self.meta.wrap_ranges[bufnr] = nil
                api.nvim_buf_clear_namespace(bufnr, self.meta.ns_id, 0, -1)
            elseif was_large then
                render_cb(event, { lazy = false })
            end
            if sync_textobject then
                sync_textobject(bufnr)
            end
        end,
    })
end

-- A new setup() replaces the mod instance but reuses its augroup.
local textobject_callbacks = {} ---@type table<string, fun()>

---@param bufnr integer
---@param callback fun()
local function remove_textobject(bufnr, callback)
    for _, mode in ipairs({ "x", "o" }) do
        for _, mapping in ipairs(api.nvim_buf_get_keymap(bufnr, mode)) do
            -- Leave user mappings alone, including replacements made after setup().
            if mapping.callback == callback then
                vim.keymap.del(mode, mapping.lhs, { buffer = bufnr })
            end
        end
    end
end

---@param group string
local function clear_textobjects(group)
    local callback = textobject_callbacks[group]
    if callback then
        for _, bufnr in ipairs(api.nvim_list_bufs()) do
            remove_textobject(bufnr, callback)
        end
        textobject_callbacks[group] = nil
    end
end

function ChunkMod:clearAutocmd()
    self:stopRender()
    api.nvim_set_decoration_provider(self.meta.ns_id, {})
    self.meta.wrap_ranges = {}
    self.meta.large_files = {}
    clear_textobjects(self.meta.augroup_name)
    BaseMod.clearAutocmd(self)
end

---@return fun(bufnr: integer)?
function ChunkMod:setupTextobject()
    clear_textobjects(self.meta.augroup_name)
    local textobject = self.conf.textobject
    local keymap = type(textobject) == "string" and textobject or textobject.keymap
    if not keymap or keymap == "" then
        return
    end
    local desc = type(textobject) == "table" and textobject.desc or nil

    local function select_chunk()
        local pos = api.nvim_win_get_cursor(0)
        local retcode, cur_chunk_range = chunkHelper.get_chunk_range({
            pos = { bufnr = 0, row = pos[1] - 1, col = pos[2] },
            use_treesitter = self.conf.use_treesitter,
        })
        if retcode ~= CHUNK_RANGE_RET.OK then
            return
        end
        local s_row = cur_chunk_range.start + 1
        local e_row = cur_chunk_range.finish + 1
        local ctrl_v = api.nvim_replace_termcodes("<C-v>", true, true, true)
        local cur_mode = vim.fn.mode()
        if cur_mode == "v" or cur_mode == "V" or cur_mode == ctrl_v then
            vim.cmd("normal! " .. cur_mode)
        end

        api.nvim_win_set_cursor(0, { s_row, 0 })
        vim.cmd("normal! V")
        api.nvim_win_set_cursor(0, { e_row, 0 })
    end

    local function sync(bufnr)
        if not api.nvim_buf_is_loaded(bufnr) then
            return
        end
        if not self:shouldRender(bufnr) then
            remove_textobject(bufnr, select_chunk)
            return
        end
        api.nvim_buf_call(bufnr, function()
            for _, mode in ipairs({ "x", "o" }) do
                if fn.maparg(keymap, mode, false, true).buffer ~= 1 then
                    vim.keymap.set(mode, keymap, select_chunk, { buffer = bufnr, desc = desc })
                end
            end
        end)
    end

    textobject_callbacks[self.meta.augroup_name] = select_chunk
    api.nvim_create_autocmd("FileType", {
        group = self.meta.augroup_name,
        callback = function(event)
            sync(event.buf)
        end,
    })
    for _, bufnr in ipairs(api.nvim_list_bufs()) do
        sync(bufnr)
    end
    return sync
end

return ChunkMod
