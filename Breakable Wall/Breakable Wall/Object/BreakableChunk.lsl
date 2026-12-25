// :SHOW:1
// :CATEGORY:Building
// :NAME:Breakable Wall
// :AUTHOR:Ferd Frederix
// :KEYWORDS:physics PhysX breakable wall bricks DreamGrid
// :CREATED:2026-12-15 23:31:19
// :EDITED:2026-12-22  20:03:42
// :ID:1151
// :NUM:2050
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Builds a linked brick wall that breaks apart when hit hard by an avatar or object.
// Every brick turns physical and flies away from the hit. Momentum of each hit is reported to the owner.
// :CODE:
// BreakableChunk.lsl - DreamGrid breakable wall test (2026-12-15)
// Put this script in EVERY prim of the wall: each brick AND the base (root).
// A hard hit on any brick breaks the whole wall: the links break, every brick
// turns physical and flies away from the hit. The base (root prim) stays put.
// Owner touch also breaks it, for testing.
//
// Tune: hits are reported to the owner as "momentum" (mass x speed, kg m/s).
// A walking avatar is roughly 100-250, a running one 300-500.

float  BREAK_MOMENTUM = 300.0; // a hit at least this hard breaks the wall
float  PUSH           = 4.0;   // how hard bricks are thrown (m/s per brick)
float  SCATTER        = 1.5;   // random sideways spread (m/s)
float  LIFETIME       = 30.0;  // seconds before a loose brick deletes itself; 0 = keep
integer REPORT        = TRUE;  // tell the owner the momentum of each hit
float  REPORT_MIN     = 20.0;  // ignore tiny bumps when reporting

integer broken = FALSE;
vector  hitPos;
vector  hitVel;
integer tries;
integer asked = FALSE; // ask once per reset, not once per brick linked

integer IsRoot()
{
    return llGetNumberOfPrims() > 1 && llGetLinkNumber() == 1;
}

AskPermission()
{
    // Only the root of a built wall needs it. A single brick being rezzed by
    // the builder must not ask, or the owner gets a dialog per brick.
    if (asked || !IsRoot() || (llGetPermissions() & PERMISSION_CHANGE_LINKS)) return;
    asked = TRUE;
    llRequestPermissions(llGetOwner(), PERMISSION_CHANGE_LINKS);
}

StartBreak(vector pos, vector vel)
{
    if (broken) return;
    llMessageLinked(LINK_SET, 0, "break", (string)pos + "|" + (string)vel);
}

default
{
    state_entry() { AskPermission(); }
    on_rez(integer p) { llResetScript(); }

    changed(integer c)
    {
        if (c & CHANGED_LINK) AskPermission();
        if (c & CHANGED_OWNER) llResetScript();
    }

    collision_start(integer n)
    {
        if (broken) return;
        integer i;
        for (i = 0; i < n; ++i)
        {
            vector v = llDetectedVel(i);
            float mass = llGetObjectMass(llDetectedKey(i));
            float momentum = mass * llVecMag(v);
            if (REPORT && momentum >= REPORT_MIN)
                llOwnerSay(llDetectedName(i) + " hit " + llGetObjectName()
                    + ": momentum " + (string)llRound(momentum)
                    + " (mass " + (string)llRound(mass) + " kg, speed "
                    + llGetSubString((string)llVecMag(v), 0, 3) + " m/s), breaks at "
                    + (string)llRound(BREAK_MOMENTUM));
            if (momentum >= BREAK_MOMENTUM)
            {
                StartBreak(llDetectedPos(i), v);
                return;
            }
        }
    }

    touch_start(integer n)
    {
        if (llDetectedKey(0) != llGetOwner()) return;
        // Push away from the toucher, as if they kicked it.
        vector dir = llVecNorm(llGetPos() - llDetectedPos(0));
        StartBreak(llDetectedPos(0), dir * 5.0);
    }

    link_message(integer sender, integer num, string msg, key id)
    {
        if (msg != "break" || broken) return;
        broken = TRUE;
        list p = llParseString2List((string)id, ["|"], []);
        hitPos = (vector)llList2String(p, 0);
        hitVel = (vector)llList2String(p, 1);

        if (llGetLinkNumber() == 1)
        {
            if (!(llGetPermissions() & PERMISSION_CHANGE_LINKS))
            {
                llOwnerSay("Cannot break: no permission to change links. Touch Yes on the permission dialog (reset the script to ask again).");
                broken = FALSE;
                return;
            }
            llSleep(0.2); // let every brick get the message first
            llOwnerSay("Breaking " + (string)(llGetNumberOfPrims() - 1) + " bricks.");
            llBreakAllLinks();
            return; // the base stays where it is
        }
        tries = 0;
        llSetTimerEvent(0.3); // wait until the links are really broken
    }

    timer()
    {
        if (llGetNumberOfPrims() > 1)
        {
            if (++tries > 20) { llSetTimerEvent(0.0); broken = FALSE; }
            return;
        }
        llSetTimerEvent(0.0);
        llSetStatus(STATUS_PHYSICS, TRUE);

        // Throw the brick along the hit direction and away from the hit point.
        vector away = llVecNorm(llGetPos() - hitPos);
        vector along = llVecNorm(hitVel);
        vector rnd = <llFrand(2.0) - 1.0, llFrand(2.0) - 1.0, llFrand(1.0)> * SCATTER;
        vector v = (along + away) * 0.5 * PUSH + rnd;
        llApplyImpulse(v * llGetMass(), FALSE);

        if (LIFETIME > 0.0) state loose;
    }
}

state loose
{
    state_entry() { llSetTimerEvent(LIFETIME); }
    timer() { llDie(); }
}
