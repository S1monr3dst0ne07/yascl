
use "lib/debug.yap"


fn main()
{
	test();
	test();
	test();

}

fn test()
{
	auto 10 ~ a;
	auto  5 ~ b;
	auto 10 ~ c;
	print("%d %d %d\n", [a - a, a - b, a - c]);
}


