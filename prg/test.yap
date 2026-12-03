

use "lib/str.yap"
use "lib/debug.yap"

fn main()
{
	print("%d\n", [Str::ToIntBase("69", 16)]);
	print("%d\n", [Str::ToIntBase("64", 16)]);
	print("%d\n", [Str::ToIntBase("AA", 16)]);
	print("%d\n", [Str::ToIntBase("aa", 16)]);
	print("%d\n", [Str::ToIntBase("bc", 16)]);
	print("%d\n", [Str::ToIntBase("df", 16)]);
}


