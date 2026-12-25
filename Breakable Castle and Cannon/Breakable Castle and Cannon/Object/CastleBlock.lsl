// :SHOW:1
// :CATEGORY:Games
// :NAME:Breakable Castle and Cannon
// :AUTHOR:Ferd Frederix
// :KEYWORDS:castle cannon physics PhysX breakable DreamGrid
// :CREATED:2026-12-21 16:58:07
// :EDITED:2026-12-22  20:03:42
// :ID:1150
// :NUM:2046
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// A breakable castle tower of 125 linked stone blocks and a cannon that shoots it down.
// CastleBuilder builds the tower; hard hits knock blocks loose. Cannon has Up/Down/Left/Right/Fire!/Build menu.
// CastleRezzer rebuilds a finished castle in seconds. Needs a physics engine such as PhysX. See Castle_HowTo.
// :CODE:
// CastleBlock.lsl - DreamGrid breakable castle tower (2026-12-21)
// Goes in the "Block" object that sits in the castle base (see CastleBuilder.lsl).
// - Rezzed by the builder: sizes itself from the start parameter.
// - Linked: tells the base about every real hit; the base decides what breaks.
// - Let go by the base after a hit: turns physical and flies away from the hit,
//   then deletes itself after LIFETIME seconds.
// - Let go by the base for a rebuild, or told "clear" on CHANNEL: deletes itself.
// Owner touch on a block = a kick, for testing.
// Every real hit throws a burst of stone chips. Put a texture named "Debris"
// in the Block to use it for the chips (else the plain particle is used).

integer CHANNEL  = -771234; // same number as CastleBuilder and Cannon
float   PUSH     = 4.0;     // how hard loose blocks are thrown (m/s)
float   SCATTER  = 1.5;     // random sideways spread (m/s)
float   LIFETIME = 30.0;    // seconds before a loose block deletes itself; 0 = keep
float   MIN_SEND = 50.0;    // smaller bumps are not sent to the base
string  DEBRIS   = "Debris"; // particle texture in this block, if any
vector  CHIP_COLOR = <0.55, 0.50, 0.45>; // stone grey-brown

integer mode;     // 0 = normal, 1 = going to fly, 2 = going to delete itself
integer tries;
vector  hitPos;
vector  hitVel;
key     root;     // the base this block belonged to
integer chips;    // a debris burst is showing; clear it soon

Debris(integer count)
{
    string tex = "";
    if (llGetInventoryType(DEBRIS) == INVENTORY_TEXTURE) tex = DEBRIS;
    llParticleSystem([
        PSYS_PART_FLAGS, PSYS_PART_INTERP_COLOR_MASK | PSYS_PART_INTERP_SCALE_MASK,
        PSYS_SRC_PATTERN, PSYS_SRC_PATTERN_EXPLODE,
        PSYS_SRC_TEXTURE, tex,
        PSYS_SRC_BURST_PART_COUNT, count, PSYS_SRC_BURST_RATE, 0.05,
        PSYS_SRC_BURST_RADIUS, 0.2,
        PSYS_SRC_BURST_SPEED_MIN, 1.5, PSYS_SRC_BURST_SPEED_MAX, 4.0,
        PSYS_SRC_ACCEL, <0.0, 0.0, -9.8>,            // chips fall
        PSYS_SRC_MAX_AGE, 0.25, PSYS_PART_MAX_AGE, 1.5,
        PSYS_PART_START_COLOR, CHIP_COLOR, PSYS_PART_END_COLOR, CHIP_COLOR * 0.6,
        PSYS_PART_START_ALPHA, 1.0, PSYS_PART_END_ALPHA, 0.2,
        PSYS_PART_START_SCALE, <0.12, 0.12, 0.0>, PSYS_PART_END_SCALE, <0.06, 0.06, 0.0>
    ]);
    // A particle system stays on the prim, and a viewer that sees the prim later
    // plays it again. Clear it once the burst is over.
    chips = TRUE;
    if (!mode) llSetTimerEvent(2.0);
}

default
{
    on_rez(integer p)
    {
        // Start parameter = size in centimetres: x * 1000000 + y * 1000 + z.
        // 0 = rezzed by hand: keep the size you made it.
        if (p > 0)
            llSetScale(<p / 1000000, (p / 1000) % 1000, p % 1000> * 0.01);
        mode = 0;
    }

    collision_start(integer n)
    {
        if (llGetLinkNumber() == 0 || mode) return; // only linked blocks report
        integer i;
        for (i = 0; i < n; ++i)
        {
            vector v = llDetectedVel(i);
            float m = llGetObjectMass(llDetectedKey(i)) * llVecMag(v);
            if (m >= MIN_SEND)
            {
                Debris(20);
                llMessageLinked(LINK_ROOT, (integer)m,
                    "hit|" + (string)llDetectedPos(i) + "|" + (string)v, llDetectedName(i));
            }
        }
    }

    touch_start(integer n)
    {
        if (llDetectedKey(0) != llGetOwner() || llGetLinkNumber() == 0) return;
        vector dir = llVecNorm(llGetPos() - llDetectedPos(0));
        Debris(20);
        // -1 = owner kick: the base treats it as a hit just hard enough to break.
        llMessageLinked(LINK_ROOT, -1, "hit|" + (string)llGetPos() + "|" + (string)(dir * 5.0), llDetectedName(0));
    }

    link_message(integer sender, integer num, string msg, key id)
    {
        if (msg == "clear")
        {
            mode = 2;
        }
        else if (llGetSubString(msg, 0, 3) == "fly|")
        {
            list p = llParseString2List(msg, ["|"], []);
            hitPos = (vector)llList2String(p, 1);
            hitVel = (vector)llList2String(p, 2);
            mode = 1;
        }
        else return;
        root = id;
        tries = 0;
        llSetTimerEvent(0.1); // wait until the base has really let go
    }

    timer()
    {
        if (chips) { chips = FALSE; llParticleSystem([]); }
        if (!mode) { llSetTimerEvent(0.0); return; } // that was only the debris clean-up
        if (llGetLinkNumber() != 0)
        {
            if (++tries > 50) { llSetTimerEvent(0.0); mode = 0; } // never let go: carry on
            return;
        }
        llSetTimerEvent(0.0);
        if (mode == 2) llDie(); // alone now, so this deletes only this block
        if (mode == 1) state loose;
    }
}

state loose
{
    state_entry()
    {
        llListen(CHANNEL, "", NULL_KEY, "clear|" + (string)root);
        llSetStatus(STATUS_PHYSICS, TRUE);
        Debris(40); // a big burst as it breaks away; it dies with the block
        // Throw the block along the hit and away from the hit point.
        vector away = llVecNorm(llGetPos() - hitPos);
        vector along = llVecNorm(hitVel);
        vector rnd = <llFrand(2.0) - 1.0, llFrand(2.0) - 1.0, llFrand(1.0)> * SCATTER;
        llApplyImpulse(((along + away) * 0.5 * PUSH + rnd) * llGetMass(), FALSE);
        llSetTimerEvent(2.0); // first clear the debris burst, then wait out LIFETIME
    }

    listen(integer ch, string name, key id, string msg)
    {
        if (llGetOwnerKey(id) == llGetOwner()) llDie();
    }

    timer()
    {
        if (chips)
        {
            chips = FALSE;
            llParticleSystem([]);
            if (LIFETIME <= 0.0) llSetTimerEvent(0.0);       // keep the block
            else if (LIFETIME > 2.0) llSetTimerEvent(LIFETIME - 2.0);
            else llDie();
            return;
        }
        llDie();
    }

    on_rez(integer p) { state default; } // a loose block taken and rezzed again
}
