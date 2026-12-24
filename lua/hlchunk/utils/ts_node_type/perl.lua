return {
    block = true,
    block_statement = true,
    conditional_statement = true, -- if / unless
    elsif = true,
    ["else"] = true,
    loop_statement = true, -- while / until
    for_statement = true, -- for / foreach
    cstyle_for_statement = true,
    postfix_for_expression = true,
    try_statement = true,
    subroutine_declaration_statement = true,
    anonymous_subroutine_expression = true,
    method_declaration_statement = true,
    anonymous_method_expression = true,
    class_statement = true,
    class_phaser_statement = true,

    -- A language-specific table replaces the generic matcher, so keep its existing matches.
    ["function"] = true,
    method = true,
    function_call_expression = true,
    method_call_expression = true,
    func0op_call_expression = true,
    func1op_call_expression = true,
    return_expression = true,
    array_element_expression = true,
    hash_element_expression = true,
    indirect_object = true,
    match_regexp = true,
    match_regexp_modifiers = true,
    format_statement = true,
    format_content = true,
}
