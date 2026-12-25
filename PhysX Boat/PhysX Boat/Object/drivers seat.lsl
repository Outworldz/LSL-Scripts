// :SHOW:1
// :CATEGORY:Boat
// :NAME:PhysX Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat vehicle physics PhysX waves DreamGrid
// :CREATED:2026-12-25 09:10:37
// :EDITED:2026-12-25  09:12:15
// :ID:1185
// :NUM:2149
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat with six speeds that rides the waves. When parked it returns to its place if it drifts, turns or tips over.
// PhysXBoat goes in the root prim, drivers seat goes in the seat prim. Needs an animation named drive reverse for backing up.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
// Drivers Seat for the PhysX Boat, by Outworldz.com
// Goes in the seat prim, not in the root prim.
// Tells the boat script in the root prim when the driver sits down or gets up:
//   link message 1 = seated, 2 = unseated. The key is the driver's.

vector   SIT_POS = <0.0, 0.0, 0.1>;     // where the driver sits, must not be all zeros
rotation SIT_ROT = <0.0, 0.0, 0.0, 1.0>;

integer SEATED   = 1;
integer UNSEATED = 2;

key gDriver = NULL_KEY;                 // who is in the seat now

default
{
    state_entry()
    {
        llSitTarget(SIT_POS, SIT_ROT);
        gDriver = llAvatarOnSitTarget();
    }

    on_rez(integer param)
    {
        llResetScript();
    }

    changed(integer what)
    {
        if (what & CHANGED_REGION_START)
        {
            gDriver = llAvatarOnSitTarget();    // the boat script starts over by itself
            return;
        }
        if (what & CHANGED_LINK)
        {
            // Passengers and new prims also cause this event, so look for a real change
            key avatar = llAvatarOnSitTarget();
            if (avatar == gDriver) return;

            if (gDriver != NULL_KEY) llMessageLinked(LINK_ROOT, UNSEATED, "", gDriver);
            gDriver = avatar;
            if (gDriver != NULL_KEY) llMessageLinked(LINK_ROOT, SEATED, "", gDriver);
        }
    }
}
