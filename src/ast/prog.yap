

use "lib/chunk.yap"
use "lib/bool.yap"
use "lib/ht.yap"

use "src/lex.yap"
use "src/ast/fndef.yap"


seq Ast::Prog
{
    FNS,
}




fn Ast::Prog::Parse(stream, ctx)
{
    put fns = Dyn::Create();

    lab loop;
        jump done ~ Lex::Done(stream);
        put content = Lex::Peek(stream);

        jump fn  ~ Str::Cmp(content, Config::FN ());
        jump seq ~ Str::Cmp(content, Config::SEQ());
        jump use ~ Str::Cmp(content, Config::USE());

        put token = Lex::PeekTok(stream);
        Error::LexError(
            token.Lex::Token::INFO,
            "Invalid toplevel prefix: %s\n", [content],
        );

    
    lab fn;
        put node = Ast::FnDef::Parse(stream);
        Dyn::Push(fns, node);
        jump loop;

    lab seq;
        Ast::Prog::ParseSeq(stream, ctx);
        jump loop;

    lab use;
        Lex::Expect(stream, Config::USE());
        put path = Lex::PopCheck(stream, Lex::Kind::DOUBLE_QUOTE);

        jump loop ~ HT::Has(ctx.Ctx::Global::PATHS, path);
        put subprog = Ast::Prog::File(path, ctx);
        Dyn::Merge(fns, subprog.Ast::Prog::FNS);

        print("using: %s\n", [path]);

        // functions are taken by self.
        Dyn::Void(subprog.Ast::Prog::FNS);
        Chunk::Void(subprog);
        jump loop;
        
    lab done;  

    put meta = Chunk::New(Ast::Prog);
    put meta.Ast::Prog::FNS = fns;
    return meta;
}

fn Ast::Prog::CheckFile(path)
{
    static FS::Struct::Stat ~ stat;
    put status = syscall(
        SYSCALL::STAT, 
        FS::ConvertPath(path), 
        stat,
    );

    jump good ~ Bool::Not(Sys::Error(status));
    put error = 0 - status;

    jump no_such_path ~ error == Sys::Errno::ENOENT;
    jump generic_error;

lab no_such_path;
    Error::PrintError("No such path or filename: `%s`", [path]);
lab generic_error;
    Error::PrintError(
        "Unable to stat path `%s`: %s", [
        path,
        Sys::ErrorMsg(status),
    ]);
lab not_readable;
    Error::PrintError("File `%s` is not readable", [path]);

lab good;
    put mode = (stat + FS::Struct::Stat::MODE).0;
    jump not_readable ~ (mode & (1 << 8)) == 0;
}

fn Ast::Prog::File(path_immu, ctx)
	// source path is assumed to be immutable,
	// and is the responsability of the caller.
{
	put path = Str::Copy(path_immu);

    // register and check file path
    HT::Set(ctx.Ctx::Global::PATHS, path, path);
    Ast::Prog::CheckFile(path);

    put stream = Lex::Tokenize(path);
    put root = Ast::Prog::Parse(stream, ctx);

    Lex::VoidStream(stream);
    return root;
}


fn Ast::Prog::ParseSeq(stream, ctx)
{
    Lex::Expect(stream, Config::SEQ());
    put name = Lex::PopCheck(stream, Lex::Kind::IDEN);
    Lex::Expect(stream, "{");

    static 4096 ~ iden;

    put i = 0;
    lab loop;
        jump done ~ Lex::Test(stream, "}", Lex::Kind::PAREN);

        put field = Lex::PopCheck(stream, Lex::Kind::IDEN);

        jump skip_assign ~ Lex::TestNeg(stream, "=", Lex::Kind::SYMBOL);
            Lex::Expect(stream, "=");
            put expr = Ast::Expr::Parse(stream);
            Ast::Expr::Resolve     (expr, ctx);
            put i = Ast::Expr::Eval(expr, ctx);
            Ast::Expr::Void(expr);
        lab skip_assign;

        Str::Format(iden, "%s::%s", [name, field]);
        HT::Set(ctx.Ctx::Global::CONSTS, iden, i);
        put i = i + 1;
        
        jump loop ~ Lex::TestNeg(stream, ",", Lex::Kind::SYMBOL);

        Lex::Expect(stream, ",");
        jump loop;
    lab done;

    // length of sequence
    HT::Set(ctx.Ctx::Global::CONSTS, name, i);

    Lex::Expect(stream, "}");
}


fn Ast::Prog::Resolve(node, ctx)
{
    put fns = node.Ast::Prog::FNS;

    put i = 0;
    lab loop;
        put func = Dyn::Ptr(fns).i;
        Ast::FnDef::Resolve(func, ctx);
        put i = i + 1;
    jump loop ~ i < Dyn::Size(fns);
}


fn Ast::Prog::Compile(node, ctx)
{
    put fns = node.Ast::Prog::FNS;

    put i = 0;
    lab loop;
        put func = Dyn::Ptr(fns).i;
        Ast::FnDef::Compile(func, ctx);
        put i = i + 1;
    jump loop ~ i < Dyn::Size(fns);
}

fn Ast::Prog::Void(node)
{
    put fns = node.Ast::Prog::FNS;

    put i = 0;
    lab loop;
        jump done ~ i == Dyn::Size(fns);
        put func = Dyn::Ptr(fns).i;
        put i = i + 1;

        Ast::FnDef::Void(func);

        jump loop;
    lab done;

    Dyn::Void(fns);
    Chunk::Void(node);
}


