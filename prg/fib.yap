
use "lib/debug.yap"

fn main()
{
    put a = 1;
    put b = 1;
    put c = 0;

    lab loop;
        put c = a + b;
        put a = b;
        put b = c;

        print("%d\n", [c]);
    jump loop ~ c < 1000000;
}


