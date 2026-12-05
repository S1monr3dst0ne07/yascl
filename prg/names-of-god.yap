
use "lib/debug.yap"
use "lib/mem.yap"
use "lib/bool.yap"

// 9 billion names of god.
// using the 26-character latin alphabet.
//   (because i don't know tibetan)

// log_26(9 * 10 ^ 9) =~ 7.03
// we'll round that down to 7 characters.



fn next(name)
{
    put i = 0;
    lab loop;
        put char = name.i;
        jump done      ~ char != 'Z';
        jump done_done ~ char == '\0';

        put name.i = 'A';
        put i = i + 1;
        jump loop;
    lab done;

    put (name.i) = char + 1;
    jump status ~ i > 5;
    return Bool::TRUE;

lab status;
    print("%s\n", [name]);
    return Bool::TRUE;

lab done_done;
    // "overhead, without any fuss, the starts were going out."
    return Bool::FALSE;
}

fn main()
{
    static 8 ~ name;
    put name.7 = '\0';
    Mem::Set(name, 'A', 7);

    lab loop;
    jump loop ~ next(name);
}




