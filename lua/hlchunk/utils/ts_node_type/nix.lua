return {
    -- Match the surrounding braces, not the binding_set inside them.
    attrset_expression = true,
    rec_attrset_expression = true,
    let_attrset_expression = true,
    binding = true,
    inherit = true,
    inherit_from = true,
    list_expression = true,
    let_expression = true,
    with_expression = true,
    if_expression = true,
    assert_expression = true,
    function_expression = true, -- arg: body and { args }: body
    formals = true,
    formal = true,
}
