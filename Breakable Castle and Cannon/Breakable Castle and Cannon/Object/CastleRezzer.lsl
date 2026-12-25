// :SHOW:1
// :CATEGORY:Games
// :NAME:Breakable Castle and Cannon
// :AUTHOR:Ferd Frederix
// :KEYWORDS:castle cannon physics PhysX breakable DreamGrid
// :CREATED:2026-12-21 18:44:14
// :EDITED:2026-12-22  20:03:42
// :ID:1150
// :NUM:2048
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// A breakable castle tower of 125 linked stone blocks and a cannon that shoots it down.
// CastleBuilder builds the tower; hard hits knock blocks loose. Cannon has Up/Down/Left/Right/Fire!/Build menu.
// CastleRezzer rebuilds a finished castle in seconds. Needs a physics engine such as PhysX. See Castle_HowTo.
// :CODE:
// CastleRezzer.lsl - DreamGrid breakable castle, fast rebuild (2026-12-21)
// Goes in a NEW base. Instead of building block by block (2 1/2 minutes),
// it rezzes a whole castle that CastleBuilder.lsl built earlier: a second or two.
//
// Setup:
// 1. Build a castle with CastleBuilder.lsl. Do not break it.
// 2. Take the whole castle (base and all) into inventory. Name it "Castle".
// 3. Make a new base (e.g. a 3 x 3 x 0.2 m slab). Put the "Castle" object and
//    this script in it.
// 4. Touch the new base, or press a cannon's [Build]: the old castle (linked
//    and loose blocks) goes, a fresh one appears on top of this base.
// 5. No permission dialog: CastleBuilder uses osForceBreakLink (USE_OSSL).
//    With USE_OSSL = FALSE the new castle asks for link permission after
//    every rebuild (OpenSim forgets it on rez); answer Yes or it cannot break.

string  CASTLE  = "Castle";             // the castle object in this prim
integer CHANNEL = -771234;              // same number as CastleBuilder, CastleBlock and Cannon
integer COPY    = -771;                 // same number as COPY in CastleBuilder
vector  OFFSET  = <0.0, 0.0, 0.2>;      // where the castle's base goes, from this prim's centre.
                                        // <0,0,0.2> sets a 0.2 m castle base on top of a 0.2 m rezzer.

integer busy;
integer rezzing;

Rebuild()
{
    if (busy) return;
    if (llGetInventoryType(CASTLE) != INVENTORY_OBJECT)
    {
        llOwnerSay("Put the castle, named \"" + CASTLE + "\", in this base first.");
        return;
    }
    busy = TRUE;
    // The key of the castle we rezzed last is kept in the description,
    // so it survives a script reset or a region restart.
    string last = llGetObjectDesc();
    if ((key)last) llRegionSay(CHANNEL, "remove|" + last);
    llSetTimerEvent(1.0); // give the old castle a moment to go
}

default
{
    state_entry()
    {
        busy = FALSE;
        rezzing = FALSE;
        llListen(CHANNEL, "", NULL_KEY, "build");
    }

    on_rez(integer p) { llResetScript(); }

    touch_start(integer n)
    {
        if (llDetectedKey(0) == llGetOwner()) Rebuild();
    }

    listen(integer ch, string name, key id, string msg)
    {
        if (llGetOwnerKey(id) == llGetOwner()) Rebuild(); // only the owner's own cannons
    }

    timer()
    {
        llSetTimerEvent(0.0);
        if (rezzing)
        {
            // Nothing came back in 10 s: parcel full, or no rez rights here.
            rezzing = FALSE;
            busy = FALSE;
            llOwnerSay("The castle did not rez. Parcel full, or no rez rights here?");
            return;
        }
        rezzing = TRUE;
        llRezAtRoot(CASTLE, llGetPos() + OFFSET * llGetRot(), ZERO_VECTOR, llGetRot(), COPY);
        llSetTimerEvent(10.0); // if nothing rezzes, free up again
    }

    object_rez(key id)
    {
        llSetTimerEvent(0.0);
        rezzing = FALSE;
        llSetObjectDesc((string)id);
        busy = FALSE;
        llOwnerSay("Castle rezzed.");
    }
}
