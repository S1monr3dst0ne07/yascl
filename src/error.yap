
use "lib/io.yap"

fn weak Error::PrintError(pattern, args)
{
    static 16384 ~ buffer1;
    static 16384 ~ buffer2;
    Str::Format(buffer1, pattern, args);
    Str::Format(buffer2, "Error: %s\n", [buffer1]);

    IO::Exit(buffer2);
}

fn weak Error::LexError(info, pattern, args)
{
    static 16384 ~ buffer1;
    static 16384 ~ buffer2;
    Str::Format(buffer1, pattern, args);
    Str::Format(buffer2, "Error in `%s` at line %d: %s\n", [
        info.Lex::Info::PATH,
        info.Lex::Info::LINENO,
        buffer1,
    ]);

    IO::Exit(buffer2);
}



