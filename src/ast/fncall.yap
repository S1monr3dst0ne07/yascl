


seq Ast::FnCall
{
    NAME,   // Str
    PARAMS, // Dyn<Ast::Expr>
    INFO,   // LexInfo
}

fn Ast::FnCall::Parse(stream, ctx, name)
{
    put info = Lex::Info(stream);
    Lex::Expect(stream, "(");
    put params = Dyn::Create();
    
    lab loop;
        jump done ~ Lex::Test(stream, ")", Lex::Kind::PAREN);
        Dyn::Push(params, Ast::Expr::Parse(stream, ctx));
        
        jump loop ~ Lex::TestNeg(stream, ",", Lex::Kind::SYMBOL);
            Lex::Expect(stream, ",");
        jump loop;
    lab done;

    Lex::Expect(stream, ")");
    put node = Chunk::New(Ast::FnCall);
    put node.Ast::FnCall::NAME   = Str::Copy(name);
    put node.Ast::FnCall::PARAMS = params;
    put node.Ast::FnCall::INFO   = info;

    return node;
}

fn Ast::FnCall::Load(node, ctx)
{
    put name   = node.Ast::FnCall::NAME;
    put params = node.Ast::FnCall::PARAMS;
    put info   = node.Ast::FnCall::INFO;
    put param_count = Dyn::Size(params);

    jump num_param_fine ~ param_count < 8;
        Error::LexError(
            info,
            "Call to function `%s` with %d parameter, only up to 7 paramters are allowed",
            name,
            param_count,
        );
    lab num_param_fine;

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
    
    jump syscall ~ Str::Diff(name, "syscall") == 0;
        //actual call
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


