
use "lib/chunk.yap"


seq Ast::Inplace
{
    EXPR, // Ast::Expr
}


fn Ast::Inplace::Parse(stream, ctx)
{
    put node = Chunk::New(Ast::Inplace);
    put node.Ast::Inplace::EXPR = Ast::Expr::Parse(stream, ctx);
    Lex::Expect(stream, ";");
    return node;
}


fn Ast::Inplace::Resolve(node, ctx)
{
    Ast::Expr::Resolve(node.Ast::Inplace::EXPR, ctx);
}


fn Ast::Inplace::Compile(node, ctx)
{
    Ast::Expr::Load(node.Ast::Inplace::EXPR, ctx);
}


fn Ast::Inplace::Void(node)
{
    Ast::Expr::Void(node.Ast::Inplace::EXPR);
    Chunk::Void(node);
}
