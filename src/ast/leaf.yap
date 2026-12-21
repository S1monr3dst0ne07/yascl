

use "lib/ht.yap"
use "src/ctx.yap"
use "src/ast/fncall.yap"

seq Ast::Leaf
{
    VALUE, // Void
    KIND,  // Ast::Leaf::Kind
    INFO,  // Lex::Info
}

seq Ast::Leaf::Kind
{
    NUMBER,
    VAR,
    CALL,
    CONST,
    META,
    STRING,
    ARRAY,
    CHAR,
    SUBEXPR,
    MINUS,
}


fn Ast::Leaf::Local::MakeLeaf(value, kind, info)
{
    put node = Chunk::New(Ast::Leaf);
    put node.Ast::Leaf::VALUE = value;
    put node.Ast::Leaf::KIND  = kind;
    put node.Ast::Leaf::INFO  = info;
    return node;
}



fn Ast::Leaf::Parse(stream)
{
    put info = Lex::Info(stream);

    jump error_unexpected ~ Lex::Test(stream, ";", Lex::Kind::END_OF_STATEMENT);
    jump error_unexpected ~ Lex::Test(stream, "}", Lex::Kind::PAREN);
    jump error_unexpected ~ Lex::Test(stream, "{", Lex::Kind::PAREN);

    put token    = Lex::PopTok(stream);
    put tok_kind = token.Lex::Token::KIND;
    put content  = token.Lex::Token::CONTENT;

    put next     = Lex::Peek(stream);

    jump char_lit  ~ tok_kind == Lex::Kind::SINGLE_QUOTE;
    jump string    ~ tok_kind == Lex::Kind::DOUBLE_QUOTE;
    jump minus     ~ (content.0) == '-';
    jump sub_expr  ~ (content.0) == '(';
    jump array     ~ (content.0) == '[';
    jump call      ~ (   next.0) == '(';
    jump dec_lit   ~ Str::IsNumber(content);
    jump hex_lit   ~ ((content.0) == '0') & ((content.1) == 'x');
    jump bin_lit   ~ ((content.0) == '0') & ((content.1) == 'b');
    jump float_lit ~ ((content.0) == '#');
    jump meta;

lab minus;
    put leaf = Ast::Leaf::Parse(stream);
    return Ast::Leaf::Local::MakeLeaf(
        leaf, Ast::Leaf::Kind::MINUS, info
    );

lab sub_expr;
    put expr = Ast::Expr::Parse(stream);
    Lex::Expect(stream, ")");

    return Ast::Leaf::Local::MakeLeaf(
        expr, Ast::Leaf::Kind::SUBEXPR, info,
    );

lab array;
    put elems = Dyn::Create();
    
    lab array_loop;
        jump array_done ~ Lex::Test(stream, "]", Lex::Kind::PAREN);

        Dyn::Push(elems, Ast::Expr::Parse(stream));

        jump array_loop ~ Lex::TestNeg(stream, ",", Lex::Kind::SYMBOL);
        Lex::Expect(stream, ",");
        jump array_loop;
    lab array_done;
    Lex::Expect(stream, "]");

    return Ast::Leaf::Local::MakeLeaf(
        elems, Ast::Leaf::Kind::ARRAY, info,
    );


lab char_lit;
    return Ast::Leaf::Local::MakeLeaf(
        Utils::Unescape(content).0, 
        Ast::Leaf::Kind::CHAR,
        info,
    );


lab string;
    return Ast::Leaf::Local::MakeLeaf(
        Utils::Unescape(Str::Copy(content)),
        Ast::Leaf::Kind::STRING,
        info,
    );


lab call;
    return Ast::Leaf::Local::MakeLeaf(
        Ast::FnCall::Parse(stream, content),
        Ast::Leaf::Kind::CALL, info
    );

lab float_lit;
    put sign = (content.1) == '-';

    put real = Str::ToInt(Lex::Pop(stream));
    Lex::Expect(stream, ".");
    put frac_str = Lex::Pop  (stream);

    put frac_len = Str::Len  (frac_str);
    put frac     = Str::ToInt(frac_str);
    put number   = Utils::FloatEncode(real, frac, frac_len, sign);

    jump make_number_node;

lab hex_lit;
    put number = Str::ToIntBase(content : 2, 16);
    jump make_number_node;
lab bin_lit;
    put number = Str::ToIntBase(content : 2,  2);
    jump make_number_node;
lab dec_lit;
    put number = Str::ToInt(content);
    jump make_number_node;

lab make_number_node;
    put node = Ast::Leaf::Local::MakeLeaf(
        number, Ast::Leaf::Kind::NUMBER, info
    );
    return node;

lab meta;
    return Ast::Leaf::Local::MakeLeaf(
        Str::Copy(content), Ast::Leaf::Kind::META, info
    );


lab error_unexpected;
    Error::LexError(info, "
    Encountered unexpected token `%s` during leaf-expression parsing.
    This might be caused by a missing parenthesis.", [Lex::Pop(stream)]);
}


fn Ast::Leaf::ResolveContainer(container, ctx)
    // assume container : Dyn<Ast::Expr>
{
    put i = 0;
    lab loop;
        jump done ~ i == Dyn::Size(container);
        Ast::Expr::Resolve(Dyn::Ptr(container).i, ctx);
        put i = i + 1;
        jump loop;
    lab done;
}


fn Ast::Leaf::Resolve(node, ctx)
    // this is complicated, because a leaf can both be ...
    //  ... the base case for recursive resolution.
    //  ... another container objects whos fields need to be resolved.
{
    put kind  = node.Ast::Leaf::KIND;
    put value = node.Ast::Leaf::VALUE;

    // recursive resolve
    jump subexpr ~ kind == Ast::Leaf::Kind::SUBEXPR;
    jump minus   ~ kind == Ast::Leaf::Kind::MINUS;
    jump call    ~ kind == Ast::Leaf::Kind::CALL;
    jump array   ~ kind == Ast::Leaf::Kind::ARRAY;

    jump done    ~ kind != Ast::Leaf::Kind::META;

    // base resolve
    jump const ~ HT::Has(ctx.Ctx::Global::CONSTS, value);
    jump var;
    
    lab const;
        put node.Ast::Leaf::KIND = Ast::Leaf::Kind::CONST;
        jump done;
    lab var;
        put node.Ast::Leaf::KIND = Ast::Leaf::Kind::VAR;
        jump done;

    lab minus;
        Ast::Leaf::Resolve(value, ctx);
        jump done;

    lab subexpr;
        Ast::Expr::Resolve(value, ctx);
        jump done;

    lab call;
        put container = value.Ast::FnCall::PARAMS;
        Ast::Leaf::ResolveContainer(container, ctx);
        jump done;

    lab array;
        Ast::Leaf::ResolveContainer(value, ctx);
        jump done;

    lab done;
}


fn Ast::Leaf::Load(node, ctx)
{
    put kind  = node.Ast::Leaf::KIND;
    put value = node.Ast::Leaf::VALUE;
    put info  = node.Ast::Leaf::INFO;

    jump load_subexpr   ~ kind == Ast::Leaf::Kind::SUBEXPR;
    jump load_minus     ~ kind == Ast::Leaf::Kind::MINUS;
    jump load_number    ~ kind == Ast::Leaf::Kind::NUMBER;
    jump load_var       ~ kind == Ast::Leaf::Kind::VAR;
    jump load_call      ~ kind == Ast::Leaf::Kind::CALL;
    jump load_const     ~ kind == Ast::Leaf::Kind::CONST;
    jump load_string    ~ kind == Ast::Leaf::Kind::STRING;
    jump load_array     ~ kind == Ast::Leaf::Kind::ARRAY;
    jump load_char      ~ kind == Ast::Leaf::Kind::CHAR;
    Error::LexError(info, "Internal error: meta node while Ast::Leaf::Load");
    jump done;

lab load_minus;
    Ast::Leaf::Load(value, ctx);
    IR::Emit(ctx, IR::Op::NEG, value);
    jump done;

lab load_char;   
lab load_number;
    IR::Emit(ctx, IR::Op::LOAD_INT, value);
    jump done;
lab load_const;
    put const = HT::Get(ctx.Ctx::Global::CONSTS, value);
    IR::Emit(ctx, IR::Op::LOAD_INT, const);
    jump done;
lab load_var;
    jump var_not_exist ~ Bool::Not(Ctx::VarExists(ctx, value));
    put addr = Ctx::VarLookup(ctx, value);
    IR::Emit(ctx, IR::Op::LOAD_LOCAL, addr);
    jump done;

lab load_subexpr;
    Ast::Expr::Load(value, ctx);
    jump done;

lab load_call;
    Ast::FnCall::Load(value, ctx);
    jump done;

lab load_string;
    IR::Emit(ctx, IR::Op::LOAD_STRING, value);
    jump done;

lab load_array;
    put value_count = Dyn::Size(value);
    IR::Emit(ctx, IR::Op::LOAD_STATIC, value_count);
    IR::Emit(ctx, IR::Op::PUSH);

    // load elements of array
    put vaddr = 0;
    lab array_loop;
        jump array_done ~ vaddr == Dyn::Size(value);
        put addr = vaddr * Config::WORD_SIZE;

        put elem = Dyn::Ptr(value).vaddr;
        Ast::Expr::Load(elem, ctx);
        IR::Emit(ctx, IR::Op::POP_AUX);
        IR::Emit(ctx, IR::Op::PUSH_AUX);
        IR::Emit(ctx, IR::Op::OFFSET_STORE, addr);

        put vaddr = vaddr + 1;
        jump array_loop;
    lab array_done;

    IR::Emit(ctx, IR::Op::POP);
    jump done;

lab var_not_exist;
    Error::LexError(info, "Variable `%s` has not been defined", [value]);

lab done;
}

fn Ast::Leaf::Store(node, ctx)
{
    put kind = node.Ast::Leaf::KIND;
    put value = node.Ast::Leaf::VALUE;
    jump subexpr ~ kind == Ast::Leaf::Kind::SUBEXPR;
    jump not_var ~ kind != Ast::Leaf::Kind::VAR;

    put addr = Ctx::VarLookup(ctx, value);
    IR::Emit(ctx, IR::Op::STORE_LOCAL, addr);

    jump done;
lab not_var;
    put info = node.Ast::Leaf::INFO;
    Error::LexError(info, "Trying to store into non-variable value");
lab subexpr;
    Ast::Expr::Store(value, ctx);
lab done;
}


fn Ast::Leaf::Collect(node, ctx)
{
    put kind = node.Ast::Leaf::KIND;
    put value = node.Ast::Leaf::VALUE;

    jump not_var ~ kind != Ast::Leaf::Kind::VAR;
        Ctx::VarAlloc(ctx, value);
    lab not_var;
}


fn Ast::Leaf::Eval(node, ctx)
{
    put kind = node.Ast::Leaf::KIND;
    put value = node.Ast::Leaf::VALUE;

    jump eval_subexpr   ~ kind == Ast::Leaf::Kind::SUBEXPR;
    jump eval_number    ~ kind == Ast::Leaf::Kind::NUMBER;
    jump eval_char      ~ kind == Ast::Leaf::Kind::CHAR;
    jump eval_const     ~ kind == Ast::Leaf::Kind::CONST;

    put info = node.Ast::Leaf::INFO;
    Error::LexError(info, "Unsupported compile-time leaf");

lab eval_char;   
lab eval_number;
    return value;

lab eval_const;
    put const = HT::Get(ctx.Ctx::Global::CONSTS, value);
    return const;

lab eval_subexpr;
    return Ast::Expr::Eval(value, ctx);

}


fn Ast::Leaf::Void(node)
{
    put kind = node.Ast::Leaf::KIND;
    put value = node.Ast::Leaf::VALUE;
    Lex::VoidInfo(node.Ast::Leaf::INFO);
    Chunk::Void(node);

    jump void_meta      ~ kind == Ast::Leaf::Kind::META;
    jump void_subexpr   ~ kind == Ast::Leaf::Kind::SUBEXPR;
    jump void_var       ~ kind == Ast::Leaf::Kind::VAR;
    jump void_call      ~ kind == Ast::Leaf::Kind::CALL;
    jump void_const     ~ kind == Ast::Leaf::Kind::CONST;
    jump void_string    ~ kind == Ast::Leaf::Kind::STRING;
    jump void_array     ~ kind == Ast::Leaf::Kind::ARRAY;
    jump done;

lab void_meta;
lab void_const;
lab void_var;
lab void_string;
    // all of these are just string identifiers.

    Chunk::Void(value);
    jump done;

lab void_subexpr;
    Ast::Expr::Void(value);
    jump done;

lab void_call;
    Ast::FnCall::Void(value);
    jump done;

lab void_array;
    put i = 0;
    lab array_loop;
        jump array_done ~ i == Dyn::Size(value);
        put elem = Dyn::Ptr(value).i;
        put i = i + 1;

        Ast::Expr::Void(elem);

        jump array_loop;
    lab array_done;

    Dyn::Void(value);
    jump done;


lab done;
}

