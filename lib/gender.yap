
// --- gender identity encoding library ---

// notice of intention:
//    this library is meant to *describe* what the gender
//    of a person is like, *NOT perscribe* what it ought to be.
//    computers are discrete machines, while gender is continuous.
//    encoding of a gender provided by this library is an approximation.

//    the library provides structures which encode one gender.
//    for a group of multiple persons or a system of personalities,
//    a superstructure which relates gender to person is needed.

// gender is encoded as a cuboidal volume in a high-dimensional space.
// a volume was chosen over less abstract concepts (like points),
// to accomodate gender identities which fluctuate over time or which
// are not known to a higher resolution.
// the dimensions in which this volumne exists, maybe be chosen freely
// from a set of given interpretations.

seq Gender::Intrp
{
    // metadata
    SPEC,            // specificity
    EXPR,            // expressiveness
    CONF,            // confidence
    KNOW,            // knowledge
    AUTISTIC,        // allistic <-> autistic
    QUEER,           // nonqueer <-> queer

    // mesadata
    FEM, MASC, ANDR, // low      <-> high
    TRANS,           // cis      <-> trans
    PRESENCE,        // agender  <-> gender
    PULRAL,          // mono     <-> poly
    FLUID,           // fixed    <-> fluid
    NONBINARY,       // binary   <-> nonbinary
    XENO,            // human    <-> xeno
    FRAG,            // coherent <-> fragmented
    NPHYS,           // physical <-> non-physical
    DEMI,            // full     <-> demi
}

seq Gender::Entry
{
    APPLY, // interpretation applies
    INF,   // infimum
    SUP,   // supremum
}

seq Gender::Config
{
    // upper 128 axes are user defined
    ENTRIES = 256,
}

fn Gender::GetEntryPtr(gender, intrp)
{
    return gender : (intrp * Gender::Entry);
}

fn Gender::CreateEmpty()
    // note: the "empty" gender is pretty meaningless.
    // it makes no statements about anything.	
    // a non existent person could be said to
    // have the "empty" gender as nothing is known
    // about their actual identity.
{
    put size = Gender::Entry * Gender::Config;
    put gender = Chunk::New(size);
    Mem::Set(gender, 0, size);
    return gender;
}

fn Gender::Set(gender, intrp, inf, sup)
{
    put entry = Gender::GetEntryPtr(gender, intrp);

    put entry.Gender::Entry::APPLY = Bool::TRUE;
    put entry.Gender::Entry::INF = inf;
    put entry.Gender::Entry::SUP = sup;
}

fn Gender::Unset(gender, intrp)
{
    put entry = Gender::GetEntryPtr(gender, intrp);

    put entry.Gender::Entry::APPLY = Bool::FALSE;
    put entry.Gender::Entry::INF = 0;
    put entry.Gender::Entry::SUP = 0;
}


