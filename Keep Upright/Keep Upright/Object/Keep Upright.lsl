// :SHOW:1
// :CATEGORY:Physics
// :NAME:Keep Upright
// :AUTHOR:Ferd Frederix
// :KEYWORDS:physics upright float flip buoy boat DreamGrid
// :CREATED:2026-12-25 08:34:34
// :EDITED:2026-12-25  09:12:11
// :ID:1184
// :NUM:2147
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Turns a floating physical object back upright if it flips over.
// Level the object first, then put this script in the root prim. It saves that position as upright and checks every 10 seconds.
// :CODE:
// Keep Upright
// Turns a floating physical object back upright if it flips over.
//
// SETUP: turn the object the right way up, THEN put this script in the root prim.
// The script remembers that position as "upright". To set it again, level the
// object and reset the script.

float CHECK_TIME = 10.0;     // seconds between checks
float MAX_TILT   = 60.0;     // degrees it may lean before it is turned back
float LIFT       = 0.5;      // metres to raise it while turning, so it does not catch

vector gUp;                  // the object's own "up" direction

default
{
    state_entry()
    {
        gUp = <0.0, 0.0, 1.0> / llGetRot();
        llSetTimerEvent(CHECK_TIME);
        llOwnerSay("Upright position saved.");
    }

    timer()
    {
        rotation rot = llGetRot();
        vector up = llVecNorm(gUp * rot);

        // Lean is small enough: nothing to do.
        if (up.z > llCos(MAX_TILT * DEG_TO_RAD)) return;

        // Smallest turn that points "up" at the sky again.
        rotation upright = rot * llRotBetween(up, <0.0, 0.0, 1.0>);

        // Physics off for a moment, so it turns cleanly and stops spinning.
        integer physical = llGetStatus(STATUS_PHYSICS);
        if (physical) llSetStatus(STATUS_PHYSICS, FALSE);
        llSetPos(llGetPos() + <0.0, 0.0, LIFT>);
        llSetRot(upright);
        if (physical) llSetStatus(STATUS_PHYSICS, TRUE);
    }
}
