
use "lib/arena.yap"

fn main()
{
	put ar = Arena::Create(200);

	print("p1\n");
	put p1 = Arena::New(ar, 150);
	print("p2\n");
	put p2 = Arena::New(ar, 10);
	print("p3\n");
	put p3 = Arena::New(ar, 10);
	print("p4\n");
	put p4 = Arena::New(ar, 150);
	print("p5\n");
	put p5 = Arena::New(ar, 20);

}



