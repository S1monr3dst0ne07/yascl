
use "lib/chunk.yap"
use "lib/ht.yap"


seq Ast::Auto
{
    WORDS, // Ast::Expr
    EXPR,  // Ast::Expr
}


fn Ast::Auto::Parse(stream)
{
    put node = Chunk::New(Ast::Auto);
    Lex::Expect(stream, Config::AUTO());
    put node.Ast::Auto::WORDS = Ast::Expr::Parse(stream);
    Lex::Expect(stream, "~");
    put node.Ast::Auto::EXPR = Ast::Expr::Parse(stream);
    Lex::Expect(stream, ";");
    return node;
}


fn Ast::Auto::Resolve(node, ctx)
{
    Ast::Expr::Resolve(node.Ast::Auto::WORDS, ctx);
    Ast::Expr::Resolve(node.Ast::Auto::EXPR , ctx);
}


fn Ast::Auto::Compile(node, ctx)
{
    Ast::Expr::Load(node.Ast::Auto::WORDS, ctx);
    IR::Emit(ctx, IR::Op::TRANSIENT);
    Ast::Expr::Store(node.Ast::Auto::EXPR, ctx);
}

fn Ast::Auto::Collect(node, ctx)
{
    Ast::Expr::Collect(node.Ast::Auto::EXPR, ctx);
}

fn Ast::Auto::Void(node)
{
    Ast::Expr::Void(node.Ast::Auto::WORDS);
    Ast::Expr::Void(node.Ast::Auto::EXPR);
    Chunk::Void(node);
}

