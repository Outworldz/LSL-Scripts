// :SHOW:1
// :CATEGORY:Boat
// :NAME:Ski Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat ski water ski tow rope HUD vehicle physics PhysX DreamGrid
// :CREATED:2026-12-24 18:09:45
// :EDITED:2026-12-25  09:12:17
// :ID:1187
// :NUM:2153
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat that tows a water skier. With no driver aboard, the skier drives the boat from a HUD.
// In the boat: boat (root prim), drivers seat (seat prim), ski rope from boat (stern prim), and the Ski Platform object in its Contents.
// In the Ski Platform: skiplatform, ski menu, one ski animation, the tow handle and the HUD.
// In the tow handle: handle. In the HUD root prim: ski hud. The boat also needs a sound named Engine and an animation named sDrive.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
// Breakwater Blue - Tow Handle Receiver
// Install inside wearable tow handle

integer TOW_CHANNEL = -827462;

announce()
{
    if (llGetAttached())
    {
        llRegionSay(
            TOW_CHANNEL,
            "HANDLE|" + (string)llGetKey()
        );
    }
}

default
{
    state_entry()
    {
        announce();

        if (llGetAttached())
            llSetTimerEvent(1.0);
    }

    attach(key avatar)
    {
        if (avatar != NULL_KEY)
        {
            announce();
            llSetTimerEvent(1.0);
        }
        else
        {
            llRegionSay(
                TOW_CHANNEL,
                "RELEASE|" + (string)llGetKey()
            );

            llSetTimerEvent(0.0);
        }
    }

    timer()
    {
        announce();
    }
}
