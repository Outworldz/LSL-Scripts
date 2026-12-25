// :SHOW:1
// :CATEGORY:Boat
// :NAME:Ski Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat ski water ski tow rope HUD vehicle physics PhysX DreamGrid
// :CREATED:2026-12-24 18:22:10
// :EDITED:2026-12-25  09:12:17
// :ID:1187
// :NUM:2156
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat that tows a water skier. With no driver aboard, the skier drives the boat from a HUD.
// In the boat: boat (root prim), drivers seat (seat prim), ski rope from boat (stern prim), and the Ski Platform object in its Contents.
// In the Ski Platform: skiplatform, ski menu, one ski animation, the tow handle and the HUD.
// In the tow handle: handle. In the HUD root prim: ski hud. The boat also needs a sound named Engine and an animation named sDrive.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
// Breakwater Blue - Dynamic Towrope
// Install in stern emitter prim

integer TOW_CHANNEL = -827462;

key handle = NULL_KEY;
key skier = NULL_KEY;       // the boat script tells us who is skiing
float lastSignal;

startRope(key target)
{
    llParticleSystem([
        PSYS_PART_FLAGS,
            PSYS_PART_TARGET_LINEAR_MASK |
            PSYS_PART_FOLLOW_SRC_MASK |
            PSYS_PART_EMISSIVE_MASK,

        PSYS_SRC_PATTERN,
            PSYS_SRC_PATTERN_DROP,

        PSYS_SRC_TARGET_KEY, target,

        PSYS_PART_START_COLOR,
            <0.85, 0.72, 0.40>,

        PSYS_PART_END_COLOR,
            <0.85, 0.72, 0.40>,

        PSYS_PART_START_ALPHA, 1.0,
        PSYS_PART_END_ALPHA, 1.0,

        PSYS_PART_START_SCALE,
            <0.055, 0.055, 0.0>,

        PSYS_PART_END_SCALE,
            <0.055, 0.055, 0.0>,

        PSYS_PART_MAX_AGE, 2.0,

        PSYS_SRC_BURST_RATE, 0.02,
        PSYS_SRC_BURST_PART_COUNT, 4,

        PSYS_SRC_BURST_RADIUS, 0.0,
        PSYS_SRC_BURST_SPEED_MIN, 0.0,
        PSYS_SRC_BURST_SPEED_MAX, 0.0,

        PSYS_SRC_ACCEL, ZERO_VECTOR,
        PSYS_SRC_MAX_AGE, 0.0
    ]);
}

default
{
    state_entry()
    {
        llParticleSystem([]);

        llListen(
            TOW_CHANNEL, "", NULL_KEY, ""
        );

        llSetTimerEvent(1.0);
    }

    link_message(integer link, integer number, string text, key id)
    {
        if (number != TOW_CHANNEL || text != "SKIER")
            return;

        skier = id;

        if (skier == NULL_KEY)
        {
            llParticleSystem([]);
            handle = NULL_KEY;
        }
    }

    listen(integer channel, string name,
           key id, string message)
    {
        // A worn handle belongs to whoever wears it, so only the skier's
        // own handle gets the rope, not one from the next boat
        if (skier == NULL_KEY || llGetOwnerKey(id) != skier)
            return;

        list data = llParseString2List(
            message, ["|"], []
        );

        string command = llList2String(data, 0);
        key target = (key)llList2String(data, 1);

        if (target != id)
            return;

        if (command == "HANDLE")
        {
            lastSignal = llGetTime();

            if (handle != target)
            {
                handle = target;
                startRope(handle);
            }
        }

        if (command == "RELEASE" &&
            target == handle)
        {
            llParticleSystem([]);
            handle = NULL_KEY;
        }
    }

    timer()
    {
        if (handle != NULL_KEY)
        {
            if (llGetTime() - lastSignal > 3.0)
            {
                llParticleSystem([]);
                handle = NULL_KEY;
            }
        }
    }
}
