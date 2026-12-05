

use "lib/str.yap"
use "lib/debug.yap"

seq test1
{
    a = 10,
    b = 20,
    c = test1::a + test1::b,
}

seq test2
{
    __first = test1,
    a,
}


fn main()
{
    print("%d\n", [test1::c]);
    print("%d\n", [test2::a]);
}


