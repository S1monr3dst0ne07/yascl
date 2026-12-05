
// https://www.youtube.com/watch?v=UreIXYFIrvk
// (yes i'm furry trash)

seq Rank
{
    TWO,
    THREE,
    FOUR,
    FIVE,
    SIX,
    SEVEN,
    EIGHT,
    NINE,
    TEN,
    JACK,
    QUEEN,
    KING,
    ACE,
}
seq Suit
{
    CLUBS,
    DIAMONDS,
    HEARTS,
    SPADES,
}
seq Card
{
    RANK, // Rank
    SUIT, // Suit
}



fn GetHighestRank(hand)
{
    put i = 0;
    put max = 0
    lab loop;
        put rank = (hand.i).Card::RANK;

        jump no_update ~ rank < max;
            put rank = max;
        lab no_update;

        put i = i + 1;
    jump loop ~ i < 5;

    return max;
}

fn CheckRankPresent(hand, ref_rank)
{
    put i = 0;
    put res = Bool::FALSE;
    lab loop;
        put iter_rank = (hand.i).Card::RANK;
        put res = res | (iter_rank == ref_rank);

        put i = i + 1;
    jump loop ~ i < 5;

    return res
}

fn CheckStraight(hand)
{
    put start = GetHighestRank(hand);

    put i = 0;
    put res = Bool::TRUE;
    lab loop;
        put res = res & CheckRankPresent(hand, start - i);

        put i = i + 1;
    jump loop ~ i < 5;
        
    return res;
}

fn CheckFlush(hand)
{
    put i = 1;
    put res = Bool::TRUE;
    put last_suit = (hand.i).Card::SUIT;
    lab loop;
        put curr_suit = (hand.i).Card::SUIT;
        put res = res & (curr_suit == last_suit);
        put last_suit = curr_suit;
        put i = i + 1;
    jump loop ~ i < 5;

    return res;
}

fn CollectHand(hand, buckets)
{
    put i = 0;
    lab loop;
        put rank = (hand.i).Card::RANK;
        put buckets.rank = (buckets.rank) + 1;
        put i = i + 1;
    jump loop ~ i < 5;
}

fn SortBuckets(buckets, len)
{
    jump done ~ len == 1;

    put i = 1;
    lab loop;
        jump right ~ (buckets.0) > (buckets.i);
            put tmp = buckets.0;
            put buckets.0 = buckets.i;
            put buckets.i = tmp;
        lab right;
        put i = i + 1;
    jump loop i < len;

    SortBuckets(buckets + 1, len - 1);

lab done;
}


fn RankHand(hand)
{
    static 13 ~ buckets;
    CollectHand(hand, buckets);
    SortBuckets(buckets, 13);

    put highest      = GetHighestRank  (hand);
    put is_straight  = CheckStraight   (hand);
    put is_flush     = CheckFlush      (hand);

    put b0 = buckets.0;
    put b1 = buckets.1;

    jump royal_flush     ~ is_straight & is_flush & (highest == Rank::ACE);
    jump straight_flush  ~ is_straight & is_flush;
    jump four_of_a_kind  ~ (b0 == 4);
    jump flush           ~ is_flush;
    jump full_house      ~ (b0 == 3) & (b1 == 2);
    jump straight        ~ is_straight;
    jump two_pair        ~ (b0 == 2) & (b1 == 2);
    jump three_of_a_kind ~ (b0 == 3);
    jump pair            ~ (b0 == 2);

    return 10;


lab royal_flush    ; return 1;
lab straight_flush ; return 2;
lab four_of_a_kind ; return 3;
lab flush          ; return 4;
lab full_house     ; return 5;
lab straight       ; return 6;
lab two_pair       ; return 7;
lab three_of_a_kind; return 8;
lab pair           ; return 9;

}



fn main()
{
    RankHand([
        [Rank::ACE, Suit::HEARTS],
        [Rank::ACE, Suit::HEARTS],
        [Rank::ACE, Suit::HEARTS],
        [Rank::ACE, Suit::HEARTS],
        [Rank::ACE, Suit::HEARTS],
    ]);
}

