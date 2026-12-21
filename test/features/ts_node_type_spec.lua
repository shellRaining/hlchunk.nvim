local assert = require("luassert")
local node_types = require("hlchunk.utils.ts_node_type")

describe("Treesitter node type registry", function()
    it("registers current and legacy Zig nodes", function()
        local zig = node_types.zig

        for _, node_type in ipairs({
            "block",
            "block_expression",
            "defer_statement",
            "errdefer_statement",
            "for_expression",
            "for_statement",
            "function_declaration",
            "if_expression",
            "if_statement",
            "initializer_list",
            "struct_initializer",
            "while_expression",
            "while_statement",
        }) do
            assert.is_true(zig[node_type])
        end

        assert.is_true(zig.Block)
        assert.is_true(zig.IfStatement)
    end)
end)
