
use "lib/chunk.yap"


seq Ast::Return
{
    VALUE, // AstExpr
}


fn Ast::Return::Parse(stream, ctx)
{
    put node = Chunk::New(Ast::Return);
    Lex::Expect(stream, Config::RETURN());
    put node.Ast::Return::VALUE = Ast::Expr::Parse(stream, ctx);
    Lex::Expect(stream, ";");
    return node;
}


fn Ast::Return::Resolve(node, ctx)
{
    Ast::Expr::Resolve(node.Ast::Return::VALUE, ctx);
}


fn Ast::Return::Compile(node, ctx)
{
    Ast::Expr::Load(node.Ast::Return::VALUE, ctx);
    IR::Emit(ctx, IR::Op::LEAVE);
}

fn Ast::Return::Void(node)
{
    Ast::Expr::Void(node.Ast::Return::VALUE);
    Chunk::Void(node);
}
