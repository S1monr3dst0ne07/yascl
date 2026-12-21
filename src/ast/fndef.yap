

use "lib/dyn.yap"

use "src/utils.yap"
use "src/config.yap"
use "src/ast/block.yap"



seq Ast::FnDef
{
    NAME,   // Str
    PARAMS, // Dyn<Str>
    BODY,   // Ast::Block
    INFO,   // Lex::Info

    // don't validate parameter count
    // at function call site. 
    WEAK,   // Bool
}






fn Ast::FnDef::Parse(stream)
{
    put node = Chunk::New(Ast::FnDef);
    put node.Ast::FnDef::WEAK = Bool::FALSE;
    
    Lex::Expect(stream, Config::FN());
    jump no_weak ~ Lex::TestNeg(stream, Config::WEAK(), Lex::Kind::IDEN);
        put node.Ast::FnDef::WEAK = Bool::TRUE;
        Lex::Expect(stream, Config::WEAK());
    lab no_weak;

    put node.Ast::FnDef::INFO = Lex::Info(stream);
    put node.Ast::FnDef::NAME = Str::Copy(Lex::PopCheck(stream, Lex::Kind::IDEN));
    Lex::Expect(stream, "(");

    put params = Dyn::Create();
    lab loop;
        jump done ~ Lex::Test(stream, ")", Lex::Kind::PAREN);
        Dyn::Push(params, Str::Copy(Lex::PopCheck(stream, Lex::Kind::IDEN)));

        jump loop ~ Lex::TestNeg(stream, ",", Lex::Kind::SYMBOL);

        Lex::Pop(stream);
        jump loop;

    lab done;
    put node.Ast::FnDef::PARAMS = params;
    
    Lex::Expect(stream, ")");
    put node.Ast::FnDef::BODY = Ast::Block::Parse(stream);

    jump param_count_warning ~ Dyn::Size(params) > Config::PARAM_LIMIT;
    return node;

lab param_count_warning;
    print("warning: fndef of `%s` uses %d parameters which exceeds the limit of %d\n", [
        node.Ast::FnDef::NAME,  
        Dyn::Size(params),  
        Config::PARAM_LIMIT,
    ]);

    return node; 
}


fn Ast::FnDef::Resolve(node, ctx)
{
    put fn_map  = ctx.Ctx::Global::FN_MAP;
    put fn_name = node.Ast::FnDef::NAME;

    // check if function has already been defined
    jump error_fn_already_defined ~ HT::Has(
        fn_map, fn_name,
    );

    // add function into global map
    HT::Set(fn_map, fn_name, node);

    // sub-resolve function body 
    Ast::Block::Resolve(
        node . Ast::FnDef::BODY,
        ctx,
    );
    jump done;

lab error_fn_already_defined;
    put fn_old = HT::Get(fn_map, fn_name);
    put info_old = fn_old.Ast::FnDef::INFO;
    Error::LexError(
        node.Ast::FnDef::INFO,
        "Function `%s` has already been defined
        Original definition in `%s` at line %d\n",
        [
            node.Ast::FnDef::NAME, 
            info_old.Lex::Info::PATH, 
            info_old.Lex::Info::LINENO,
        ],
    );

lab done;
}

fn Ast::FnDef::Compile(node, ctx)
{
    put local_super_ctx = ctx.Ctx::Global::LOCAL;
    put local_ctx = Ctx::MakeLocal(node.Ast::FnDef::NAME);
    put ctx.Ctx::Global::LOCAL = local_ctx;

    // collect local variables and prepare stack frame
    Ast::FnDef::Collect(node, ctx);
    put local_count = (local_ctx.Ctx::Local::VARS).HT::LENGTH;
    put frame_size = local_count * Config::WORD_SIZE;

    // function entry point
    HT::Set(
        ctx.Ctx::Global::DEF_TABLE, // table
        node.Ast::FnDef::NAME,      // from it's name
        IR::Emit(                   // to   it's node
            ctx, 
            IR::Op::REF,
            node.Ast::FnDef::NAME,
        ), 
    );

    IR::Emit(ctx, IR::Op::ENTER, frame_size);

    // populate parameter variables.
    put params = node.Ast::FnDef::PARAMS;
    put i = 0;
    lab param_loop;
        jump param_done ~ i == Dyn::Size(params);

        put param_name = Dyn::Ptr(params).i;
        put param_addr = Ctx::VarLookup(ctx, param_name);
        IR::Emit(ctx, IR::Op::LOAD_PARAM, i);
        IR::Emit(ctx, IR::Op::STORE_LOCAL, param_addr);
        
        put i = i + 1;
        jump param_loop;
    lab param_done;
        
    // body
    Ast::Block::Compile(node.Ast::FnDef::BODY, ctx);

    // function exit
    IR::Emit(ctx, IR::Op::LOAD_INT, 0); //default return value
    IR::Emit(ctx, IR::Op::LEAVE);

    // link function scope
    Ctx::LinkLocal(ctx);

    // void subctx, restore superctx
    Ctx::VoidLocal(local_ctx);
    put ctx.Ctx::Global::LOCAL = local_super_ctx;

}



fn Ast::FnDef::Collect(node, ctx)
{
    put params = node.Ast::FnDef::PARAMS;
    
    // collection local variable from
    // function parameters.
    put i = 0;
    lab loop;
        jump done ~ i == Dyn::Size(params);

        put param_name = Dyn::Ptr(params).i;
        Ctx::VarAlloc(ctx, param_name);
        
        put i = i + 1;
        jump loop;
    lab done;

    put body = node.Ast::FnDef::BODY;
    Ast::Block::Collect(body, ctx);
}

fn Ast::FnDef::Void(node)
{
    put params = node.Ast::FnDef::PARAMS;
    put i = 0;
    lab loop;
        jump done ~ i == Dyn::Size(params);
        put param_name = Dyn::Ptr(params).i;

        Chunk::Void(param_name);
        
        put i = i + 1;
        jump loop;
    lab done;
    
    Dyn::Void(node.Ast::FnDef::PARAMS);
    Lex::VoidInfo(node.Ast::FnDef::INFO);
    Chunk::Void(node.Ast::FnDef::NAME);
    Ast::Block::Void(node.Ast::FnDef::BODY);
    Chunk::Void(node);
}

