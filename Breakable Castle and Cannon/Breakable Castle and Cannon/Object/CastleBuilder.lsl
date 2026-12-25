// :SHOW:1
// :CATEGORY:Games
// :NAME:Breakable Castle and Cannon
// :AUTHOR:Ferd Frederix
// :KEYWORDS:castle cannon physics PhysX breakable DreamGrid
// :CREATED:2026-12-21 18:43:52
// :EDITED:2026-12-25  09:12:08
// :ID:1150
// :NUM:2047
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// A breakable castle tower of 125 linked stone blocks and a cannon that shoots it down.
// CastleBuilder builds the tower; hard hits knock blocks loose. Cannon has Up/Down/Left/Right/Fire!/Build menu.
// CastleRezzer rebuilds a finished castle in seconds. Needs a physics engine such as PhysX. See Castle_HowTo.
// :CODE:
// CastleBuilder.lsl - DreamGrid breakable castle tower (2026-12-21)
// Goes in the BASE (a 3 x 3 x 0.2 m slab). The base stays put and is the root.
// It builds a tower and links every block to itself:
//   - a hollow tower of blocks, TOWER wide, HEIGHT tall
//   - a flat floor, TOP x TOP, on top of the tower
//   - TOP_ROWS full rows of blocks round the edge of the floor
//   - one more row with every other block left out (battlements)
// If the base has "wall" in its name, it builds a straight wall instead:
// WALL wide, one block thick, WALL_ROWS blocks tall, along the base's X axis.
// A hard hit (cannonball, fast avatar) knocks loose the blocks near the hit.
// A harder hit makes a bigger hole.
//
// Rebuild: the owner touches the base, or a Cannon's [Build] button.
// Both remove every block of this castle (linked or loose) and build again.
//
// Inventory of the base: this script and an object named "Block"
// (any box with CastleBlock.lsl in it; the builder sets each block's size).
// See Castle_HowTo.txt.
//
// Fast rebuild: take the finished castle into inventory and put it in a
// CastleRezzer.lsl base. A castle rezzed by that base (start parameter COPY)
// runs in state "copy": it never builds, it only breaks, and it deletes itself
// (and its loose blocks) when its rezzer says "remove".

string  BLOCK    = "Block";
integer CHANNEL  = -771234;              // same number in CastleBlock, Cannon and CastleRezzer
integer COPY     = -771;                 // start parameter CastleRezzer uses; same number there
integer USE_OSSL = TRUE;                 // TRUE = osForceCreateLink/osForceBreakLink: no permission
                                         // dialog, ever. Needs the owner to be estate owner/manager or
                                         // parcel owner (DreamGrid osslEnable.ini). FALSE = plain LSL
                                         // plus a Yes dialog after every rez (OpenSim forgets it).
vector  SIZE     = <0.5, 0.5, 0.5>;     // one block: length, wall depth, height
float   GAP      = 0.01;                 // blocks are made this much smaller than SIZE, so they never overlap
float   TOWER    = 2.0;                  // tower outside width (m)
float   HEIGHT   = 3.0;                  // tower wall height (m)
float   TOP      = 3.0;                  // floor width (m)
float   FLOOR_T  = 0.2;                  // floor thickness (m)
integer TOP_ROWS = 2;                    // full rows round the floor, before the battlements
float   WALL     = 4.0;                  // wall width (m), when the base is named "... wall"
integer WALL_ROWS = 4;                   // wall height, in blocks

float   BREAK_MOMENTUM = 300.0;          // a hit at least this hard knocks blocks loose (kg m/s)
float   RADIUS         = 1.0;            // blocks this close to a BREAK_MOMENTUM hit fly off (m)
float   MAX_RADIUS     = 3.0;            // the biggest hole a very hard hit can make (m)
integer REPORT         = TRUE;           // tell the owner how hard each hit was
float   REPORT_MIN     = 50.0;           // do not report tiny bumps

list    plan;          // strided 3: [offset from base, size code, turned 90 degrees]
integer next;
integer building = FALSE;
integer buildAfterPermission = FALSE;
integer phase;         // timer use: 1 = waiting to start a build, 2 = watchdog while building
integer total;

integer CanLink()
{
    if (USE_OSSL) return TRUE;
    return (llGetPermissions() & PERMISSION_CHANGE_LINKS) != 0;
}

AskLink()
{
    if (!USE_OSSL) llRequestPermissions(llGetOwner(), PERMISSION_CHANGE_LINKS);
}

Link(key id)
{
    // Both sleep 1 s. TRUE keeps this base as the root.
    if (USE_OSSL) osForceCreateLink(id, TRUE);
    else llCreateLink(id, TRUE);
}

Unlink(integer n)
{
    if (USE_OSSL) osForceBreakLink(n);
    else llBreakLink(n);
}

UnlinkAll()
{
    if (USE_OSSL) osForceBreakAllLinks();
    else llBreakAllLinks();
}

integer SizeCode(vector s)
{
    // The block reads its size from its start parameter: x, y, z in centimetres.
    return llRound(s.x * 100) * 1000000 + llRound(s.y * 100) * 1000 + llRound(s.z * 100);
}

list Ring(float d, integer course, float z, integer battlements)
{
    // One course of blocks round a square, d metres on the outside.
    // Sides 0,1 run along X, sides 2,3 along Y. One pair runs the full width,
    // the other fits between them; they swap every course so the corners interlock.
    list out = [];
    integer s;
    for (s = 0; s < 4; ++s)
    {
        integer alongX = (s < 2);
        integer full = (alongX != (course % 2));
        float span = d;
        if (!full) span = d - 2.0 * SIZE.y;
        integer n = llRound(span / SIZE.x);
        if (n < 1) n = 1;
        float pitch = span / n;
        float across = d * 0.5 - SIZE.y * 0.5;
        if (s % 2) across = -across;
        integer code = SizeCode(<pitch - GAP, SIZE.y - GAP, SIZE.z - GAP>);
        integer k;
        for (k = 0; k < n; ++k)
        {
            integer keep = TRUE;
            if (battlements)
            {
                // Count cells along the whole side, corners included, and keep
                // every other one from each end, so both corners always stand.
                integer g = k;
                integer cells = n;
                if (!full) { g = k + 1; cells = n + 2; }
                integer m = g;
                if (cells - 1 - g < m) m = cells - 1 - g;
                keep = (m % 2 == 0);
            }
            if (keep)
            {
                float along = -span * 0.5 + pitch * (k + 0.5);
                if (alongX) out += [<along, across, z>, code, FALSE];
                else        out += [<across, along, z>, code, TRUE];
            }
        }
    }
    return out;
}

MakePlan()
{
    plan = [];
    float baseTop = llGetScale().z * 0.5;
    integer r;
    if (llSubStringIndex(llToLower(llGetObjectName()), "wall") >= 0)
    {
        integer n = llRound(WALL / SIZE.x);
        if (n < 1) n = 1;
        float pitch = WALL / n;
        integer code = SizeCode(<pitch - GAP, SIZE.y - GAP, SIZE.z - GAP>);
        integer k;
        for (r = 0; r < WALL_ROWS; ++r)
            for (k = 0; k < n; ++k)
                plan += [<-WALL * 0.5 + pitch * (k + 0.5), 0.0, baseTop + SIZE.z * (r + 0.5)>, code, FALSE];
        return;
    }
    integer rows = llRound(HEIGHT / SIZE.z);
    for (r = 0; r < rows; ++r)
        plan += Ring(TOWER, r, baseTop + SIZE.z * (r + 0.5), FALSE);

    float floorZ = baseTop + SIZE.z * rows + FLOOR_T * 0.5;
    plan += [<0.0, 0.0, floorZ>, SizeCode(<TOP - GAP, TOP - GAP, FLOOR_T - GAP>), FALSE];

    float topZ = floorZ + FLOOR_T * 0.5;
    for (r = 0; r <= TOP_ROWS; ++r)
        plan += Ring(TOP, r, topZ + SIZE.z * (r + 0.5), r == TOP_ROWS);
}

RezNext()
{
    if (next >= llGetListLength(plan))
    {
        building = FALSE;
        plan = [];
        phase = 0;
        llSetTimerEvent(0.0);
        llOwnerSay("Castle built: " + (string)total + " blocks.");
        return;
    }
    vector off = llList2Vector(plan, next);
    rotation r = llGetRot();
    if (llList2Integer(plan, next + 2)) r = llEuler2Rot(<0.0, 0.0, PI_BY_TWO>) * r;
    phase = 2;
    llSetTimerEvent(15.0); // watchdog: no block in 15 s means the build is stuck
    llRezObject(BLOCK, llGetPos() + off * llGetRot(), ZERO_VECTOR, r, llList2Integer(plan, next + 1));
}

Clear()
{
    // Loose blocks of this castle listen for this and delete themselves.
    llRegionSay(CHANNEL, "clear|" + (string)llGetKey());
    if (llGetObjectPrimCount(llGetKey()) > 1)
    {
        // Linked blocks: tell them first, then let go. Each deletes itself once it is free.
        llMessageLinked(LINK_ALL_CHILDREN, 0, "clear", llGetKey());
        UnlinkAll();
    }
}

Rebuild()
{
    if (llGetInventoryType(BLOCK) != INVENTORY_OBJECT)
    {
        llOwnerSay("Put an object named \"" + BLOCK + "\" (with CastleBlock.lsl in it) in this base first.");
        return;
    }
    if (!CanLink())
    {
        buildAfterPermission = TRUE;
        AskLink();
        return;
    }
    building = TRUE;
    Clear();
    MakePlan();
    next = 0;
    total = 0;
    llOwnerSay("Building " + (string)(llGetListLength(plan) / 3) + " blocks (about "
        + (string)llRound(llGetListLength(plan) / 3 * 1.1) + " seconds)...");
    phase = 1;
    llSetTimerEvent(2.0); // give the old blocks time to go
}

Hit(vector pos, vector vel, float momentum, string who)
{
    if (building) return;
    // Loose blocks bump the tower all the time: report those only when they break it.
    if (REPORT && momentum >= REPORT_MIN && (who != BLOCK || momentum >= BREAK_MOMENTUM))
        llOwnerSay(who + " hit the castle: momentum " + (string)llRound(momentum)
            + ", breaks at " + (string)llRound(BREAK_MOMENTUM));
    if (momentum < BREAK_MOMENTUM) return;
    if (!CanLink())
    {
        llOwnerSay("Cannot break: no permission to change links. Answer Yes on the dialog.");
        AskLink();
        return;
    }
    float radius = RADIUS * llSqrt(momentum / BREAK_MOMENTUM);
    if (radius > MAX_RADIUS) radius = MAX_RADIUS;

    string data = "fly|" + (string)pos + "|" + (string)vel;
    integer i;
    // Count down, so breaking link i does not renumber the links still to check.
    // llGetObjectPrimCount leaves out avatars sitting on the castle.
    for (i = llGetObjectPrimCount(llGetKey()); i > 1; --i)
    {
        vector p = llList2Vector(llGetLinkPrimitiveParams(i, [PRIM_POSITION]), 0);
        if (llVecDist(p, pos) <= radius)
        {
            llMessageLinked(i, 0, data, llGetKey()); // tell the block before it is let go
            Unlink(i);
        }
    }
}

LinkHit(integer num, string msg, key id)
{
    // From a block: "hit|pos|vel", num = momentum (or -1 for an owner touch), id = who
    if (llGetSubString(msg, 0, 3) != "hit|") return;
    list p = llParseString2List(msg, ["|"], []);
    float m = (float)num;
    if (num < 0) m = BREAK_MOMENTUM;
    Hit((vector)llList2String(p, 1), (vector)llList2String(p, 2), m, (string)id);
}

CollisionHit(integer n)
{
    // The base itself was hit.
    integer i;
    for (i = 0; i < n; ++i)
    {
        vector v = llDetectedVel(i);
        Hit(llDetectedPos(i), v, llGetObjectMass(llDetectedKey(i)) * llVecMag(v), llDetectedName(i));
    }
}

CopyStart()
{
    // A castle rezzed whole by CastleRezzer. OpenSim forgets script permissions
    // on every rez, so (without USE_OSSL) ask again: without it the castle cannot break.
    building = FALSE;
    llListen(CHANNEL, "", NULL_KEY, "remove|" + (string)llGetKey());
    AskLink();
}

default
{
    state_entry()
    {
        llListen(CHANNEL, "", NULL_KEY, "build");
        AskLink();
    }

    on_rez(integer p)
    {
        if (p == COPY) state copy;
        else llResetScript();
    }

    changed(integer c)
    {
        if (c & CHANGED_OWNER) llResetScript();
    }

    touch_start(integer n)
    {
        if (llDetectedKey(0) != llGetOwner()) return;
        if (building) { llOwnerSay("Still building, block " + (string)(next / 3 + 1) + "."); return; }
        Rebuild();
    }

    listen(integer ch, string name, key id, string msg)
    {
        if (llGetOwnerKey(id) != llGetOwner()) return; // only the owner's own cannons
        if (building) return;
        Rebuild();
    }

    run_time_permissions(integer p)
    {
        if (!(p & PERMISSION_CHANGE_LINKS)) return;
        if (buildAfterPermission)
        {
            buildAfterPermission = FALSE;
            Rebuild();
        }
    }

    object_rez(key id)
    {
        if (!building) return;
        Link(id);
        ++total;
        next += 3;
        RezNext();
    }

    timer()
    {
        llSetTimerEvent(0.0);
        if (phase == 1) { RezNext(); return; }
        if (phase == 2)
        {
            building = FALSE;
            plan = [];
            llOwnerSay("Build stopped at block " + (string)(total + 1)
                + ": nothing rezzed for 15 s. Parcel full, or no rez rights here?");
        }
        phase = 0;
    }

    link_message(integer sender, integer num, string msg, key id) { LinkHit(num, msg, id); }

    collision_start(integer n) { CollisionHit(n); }
}

state copy
{
    state_entry() { CopyStart(); }

    on_rez(integer p)
    {
        if (p == COPY) CopyStart(); // rezzed again by a rezzer: new key, new listener
        else llResetScript();       // rezzed by hand: a normal builder base again
    }

    changed(integer c)
    {
        if (c & CHANGED_OWNER) llResetScript();
    }

    touch_start(integer n)
    {
        if (llDetectedKey(0) != llGetOwner()) return;
        if (!CanLink()) AskLink();
        else
            llOwnerSay("Rezzed castle: rebuild it with the rezzer base or a cannon's Build.");
    }

    run_time_permissions(integer p)
    {
        if (p & PERMISSION_CHANGE_LINKS) llOwnerSay("Castle ready to break.");
    }

    listen(integer ch, string name, key id, string msg)
    {
        // "remove|<my key>" from my rezzer: loose blocks go, then the whole castle.
        if (llGetOwnerKey(id) != llGetOwner()) return;
        llRegionSay(CHANNEL, "clear|" + (string)llGetKey());
        llDie(); // the root dies, so every linked block goes with it
    }

    link_message(integer sender, integer num, string msg, key id) { LinkHit(num, msg, id); }

    collision_start(integer n) { CollisionHit(n); }
}
