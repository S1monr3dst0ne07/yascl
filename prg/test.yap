
use "lib/debug.yap"

fn main()
{
	put a = "the yascl \"lexer\" should be fine with this now...";
	put b = '\'';

	print("%s\n", [a]);
	print("this should be a single quote: %c\n", [b]);

}



