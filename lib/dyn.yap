

use "lib/chunk.yap"
use "lib/bool.yap"


seq Dyn
{
    SIZE,
    CAPACITY,
    CONTAINER,
}

fn Dyn::Size(list)
{
    return list.Dyn::SIZE;
}
fn Dyn::Ptr(list)
    // shorthand for get/set access.
{
    return list.Dyn::CONTAINER;
}


fn Dyn::CreatePopulate(size, capacity, container)
{
    put list = Chunk::New(Dyn);
    put list.Dyn::SIZE      = size;
    put list.Dyn::CAPACITY  = capacity;
    put list.Dyn::CONTAINER = container;
    return list;
}

fn Dyn::CreateUseChunk(container)
{
    put size = Chunk::Size(container);
    return Dyn::CreatePopulate(
        size, size, // cap = size
        container,
    );
}


fn Dyn::CreatePreAlloc(words)
{
    return Dyn::CreatePopulate(
        0,
        words,
        Chunk::New(words),
    );
}


fn Dyn::Create()
{
    return Dyn::CreatePreAlloc(1);
}


fn Dyn::CreateCopyChunk(chunk)
{
    put other = Chunk::Copy(chunk);
    return Dyn::CreateUseChunk(other);
}


fn Dyn::Copy(list)
{
    return Dyn::CreateCopyChunk(list.Dyn::CONTAINER);
}

fn Dyn::Void(list)
{
    Chunk::Void(list.Dyn::CONTAINER);
    Chunk::Void(list);
}



fn Dyn::Recap(list, cap)
{
    jump invalid ~ cap < list.Dyn::SIZE;

    put container = Chunk::New(cap);

    Mem::Cpy(
        container,
        list.Dyn::CONTAINER,
        list.Dyn::SIZE,
    );

    Chunk::Void(list.Dyn::CONTAINER);

    put list.Dyn::CAPACITY  = cap;
    put list.Dyn::CONTAINER = container;

    return Bool::TRUE;

lab invalid;
    return Bool::FALSE;
}


fn Dyn::Inc(list)
{
    put capa = list.Dyn::CAPACITY;
    put size = Dyn::Size(list);
    put bigg = capa << 1;

    jump fine ~ capa > size;
        Dyn::Recap(list, bigg); 
    lab fine; 

    put list.Dyn::SIZE = size + 1;
    return size;
}

fn Dyn::Insert(list, index, elem)
    // returns success.
    // only failure is bounds violation. 
{
    Dyn::Inc(list);

    jump out_of_bounds ~ index > (list.Dyn::SIZE);
    put pos = Dyn::Ptr(list) : index;

    Mem::CpyB(
        pos : 1, pos,
        Dyn::Size(list) - index,
    );

    put (list.Dyn::CONTAINER).index = elem;

    return Bool::TRUE;
lab out_of_bounds;
    return Bool::FALSE;
}



fn Dyn::Erase(list, index)
    // returns success.
    // only failure is bounds violation. 
{
    jump out_of_bounds ~ Dyn::Size(list) == 0;
    put new_size = (list.Dyn::SIZE) - 1;
    put pos = Dyn::Ptr(list) : index;

    Mem::CpyF(
        pos, pos : 1,
        new_size - index,
    );

    put list.Dyn::SIZE = new_size;
    
    return Bool::TRUE;
lab out_of_bounds;
    return Bool::FALSE;
}


fn Dyn::Push(list, elem)
    // push to end of list.
{
    put idx = Dyn::Inc(list);
    put Dyn::Ptr(list).idx = elem;
}

fn Dyn::Pop(list)
    // pop from end of list.
{
    jump empty ~ (list.Dyn::SIZE) == 0;

    put new_size = (list.Dyn::SIZE) - 1;
    put elem = Dyn::Ptr(list).new_size;
    put list.Dyn::SIZE = new_size;

    return elem;

lab empty;
    return Mem::NULL;
}



fn Dyn::Merge(list, other)
{
    put list_size  = Dyn::Size(list);
    put other_size = Dyn::Size(other);

    put new_size = list_size + other_size;
    Dyn::Recap(list, new_size);

    Mem::Cpy(
        Dyn::Ptr(list ) : Dyn::Size(list ),
        Dyn::Ptr(other),  Dyn::Size(other),
    );

    put list.Dyn::SIZE = new_size;
}



