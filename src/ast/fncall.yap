


seq Ast::FnCall
{
    NAME,    // Str
    PARAMS,  // Dyn<Ast::Expr>
    INFO,    // LexInfo
    SYSCALL, // Bool
}

fn Ast::FnCall::Parse(stream, name)
{
    put info = Lex::Info(stream);
    Lex::Expect(stream, "(");
    put params = Dyn::Create();
    
    lab loop;
        jump done ~ Lex::Test(stream, ")", Lex::Kind::PAREN);
        Dyn::Push(params, Ast::Expr::Parse(stream));
        
        jump loop ~ Lex::TestNeg(stream, ",", Lex::Kind::SYMBOL);
            Lex::Expect(stream, ",");
        jump loop;
    lab done;

    Lex::Expect(stream, ")");
    put node = Chunk::New(Ast::FnCall);
    put node.Ast::FnCall::NAME    = Str::Copy(name);
    put node.Ast::FnCall::PARAMS  = params;
    put node.Ast::FnCall::INFO    = info;
    put node.Ast::FnCall::SYSCALL = Str::Cmp(name, "syscall");

    return node;
}

fn Ast::FnCall::Validate(node, ctx)
{
    // can't validate syscalls
    jump pass ~ node.Ast::FnCall::SYSCALL;

    put    info = node.Ast::FnCall::INFO;
    put fn_name = node.Ast::FnCall::NAME;

    put fn_node = HT::Get(ctx.Ctx::Global::FN_MAP, fn_name);
    jump error_fn_not_defined ~ fn_node == Mem::NULL;

    put    param_count = Dyn::Size(   node.Ast::FnCall::PARAMS);
    put fn_param_count = Dyn::Size(fn_node.Ast::FnDef::PARAMS );
    put fn_info        = fn_node.Ast::FnDef::INFO;

    // validate total parameter count.
    jump error_too_many_params ~ param_count > 7;

    // validate parameter count in relation to calling target fn.
    jump error_param_count_mismatch ~ 
        (param_count != fn_param_count) &
        Bool::Not(fn_node.Ast::FnDef::WEAK);

    jump pass;


lab error_too_many_params;
    Error::LexError(
        info,
        "Call to function `%s` with %d parameters, but only up to 7 paramters are allowed",
        [fn_name, param_count],
    );

lab error_param_count_mismatch;
    Error::LexError(
        info,
        "Call to function `%s` with %d parameters, but function takes %d parameters",
        [fn_name, param_count, fn_param_count],
    );

lab error_fn_not_defined;
    Error::LexError(
        info,
        "Call to function `%s`, but no such function is defined",
        [fn_name],
    );

lab pass;
}


fn Ast::FnCall::Load(node, ctx)
{
    put name   = node.Ast::FnCall::NAME;
    put params = node.Ast::FnCall::PARAMS;
    put param_count = Dyn::Size(params);

    Ast::FnCall::Validate(node, ctx);

    // push call results
    put i = 0;
    lab push_loop;
        jump push_done ~ i == param_count;
        put param = Dyn::Ptr(params).i;
        put i = i + 1;

        Ast::Expr::Load(param, ctx);
        IR::Emit(ctx, IR::Op::PUSH);
        jump push_loop;
    lab push_done;

    // pop into passing regs
    lab pop_loop;
        jump pop_done ~ i == 0;
        put i = i - 1;
        IR::Emit(ctx, IR::Op::POP);
        IR::Emit(ctx, IR::Op::STORE_PARAM, i);
        jump pop_loop;
    lab pop_done;
    
    jump syscall ~ node.Ast::FnCall::SYSCALL;
        Dyn::Push(
            ctx.Ctx::Global::CALL_TABLE,
            IR::Emit(ctx, IR::Op::CALL, name),
        );
        jump done;

    lab syscall;
        IR::Emit(ctx, IR::Op::SYSCALL);
        jump done;


lab done;
}




fn Ast::FnCall::Void(node)
{
    put params       = node.Ast::FnCall::PARAMS;
    put params_count = Dyn::Size(params);
    put params_ptr   = Dyn::Ptr (params);

    put i = 0;
    lab loop;
        jump done ~ i == params_count;
        put param = params_ptr.i;
        put i = i + 1;

        Ast::Expr::Void(param);
        jump loop;
    lab done;

    Dyn::Void    (node.Ast::FnCall::PARAMS);
    Lex::VoidInfo(node.Ast::FnCall::INFO  );
    Chunk::Void  (node.Ast::FnCall::NAME  );
    Chunk::Void  (node                    );
}


