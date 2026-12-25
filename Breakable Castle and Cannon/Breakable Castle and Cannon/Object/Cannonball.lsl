// :SHOW:1
// :CATEGORY:Games
// :NAME:Breakable Castle and Cannon
// :AUTHOR:Ferd Frederix
// :KEYWORDS:castle cannon physics PhysX breakable DreamGrid
// :CREATED:2026-12-21 16:48:56
// :EDITED:2026-12-25  09:12:08
// :ID:1150
// :NUM:2045
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// A breakable castle tower of 125 linked stone blocks and a cannon that shoots it down.
// CastleBuilder builds the tower; hard hits knock blocks loose. Cannon has Up/Down/Left/Right/Fire!/Build menu.
// CastleRezzer rebuilds a finished castle in seconds. Needs a physics engine such as PhysX. See Castle_HowTo.
// :CODE:
// Cannonball.lsl - DreamGrid castle cannon (2026-12-21)
// Goes in the "Cannonball": a sphere, about 0.4 m. Put it in the Cannon's barrel.
// When the cannon fires it (start parameter = speed) the ball turns temporary
// and physical, launches itself along the shot, and deletes itself
// after LIFE seconds. Rezzed by hand (start parameter 0) it does nothing,
// so you can still edit it.

float LIFE    = 15.0;    // seconds in flight before it is deleted
float BALL_DENSITY = 3000.0;  // heavier than water (1000), so it hits harder

default
{
    on_rez(integer p)
    {
        if (p <= 0) return;
        // The Fast call: llSetPrimitiveParams sleeps 0.2 s, and the ball falls meanwhile.
        llSetLinkPrimitiveParamsFast(LINK_THIS, [PRIM_TEMP_ON_REZ, TRUE, PRIM_PHANTOM, FALSE, PRIM_PHYSICS, TRUE]);
        llSetStatus(STATUS_DIE_AT_EDGE, TRUE);
        llSetPhysicsMaterial(DENSITY, 0.0, 0.0, 0.0, BALL_DENSITY);
        // The cannon rezzed it pointing along the shot (its X axis). Always launch:
        // a ball that was not physical when rezzed lost the speed the cannon gave it.
        llSetVelocity(llRot2Fwd(llGetRot()) * (float)p, FALSE);
        llSetTimerEvent(LIFE);
    }

    timer() { llDie(); }
}
