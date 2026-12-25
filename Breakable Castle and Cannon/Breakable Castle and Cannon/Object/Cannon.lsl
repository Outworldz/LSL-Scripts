// :SHOW:1
// :CATEGORY:Games
// :NAME:Breakable Castle and Cannon
// :AUTHOR:Ferd Frederix
// :KEYWORDS:castle cannon physics PhysX breakable DreamGrid
// :CREATED:2026-12-21 16:58:30
// :EDITED:2026-12-22  20:03:42
// :ID:1150
// :NUM:2044
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// A breakable castle tower of 125 linked stone blocks and a cannon that shoots it down.
// CastleBuilder builds the tower; hard hits knock blocks loose. Cannon has Up/Down/Left/Right/Fire!/Build menu.
// CastleRezzer rebuilds a finished castle in seconds. Needs a physics engine such as PhysX. See Castle_HowTo.
// :CODE:
// Cannon.lsl - DreamGrid castle cannon (2026-12-21)
// Goes in the BARREL: a plain cylinder (its long axis is its own Z axis).
// The barrel can be a single prim, or a child prim on a carriage (then it
// turns relative to the carriage, and the carriage stays put).
// Inventory of the barrel: this script and an object named "Cannonball"
// (a sphere with Cannonball.lsl in it). Any sound in the barrel plays on Fire!.
// Fire! shows a flash of flame, then a cloud of smoke, at the muzzle. Put
// textures named "Flame" and "Smoke" in the barrel to use your own particles.
//
// Touch the barrel: [Up] [Down] [Left] [Right] [Fire!] [Build]
// [Build] tells the owner's castles (CastleBuilder.lsl) to clear and rebuild.

string  BALL       = "Cannonball";
integer CHANNEL    = -771234;   // same number as CastleBuilder and CastleBlock
float   SPEED      = 20.0;      // ball speed (m/s). Over ~25 a ball can pass through a 0.5 m block.
float   STEP       = 5.0;       // degrees per press
float   MIN_PITCH  = -10.0;     // lowest aim (degrees above level)
float   MAX_PITCH  = 60.0;      // highest aim
float   RELOAD     = 1.0;       // seconds between shots
integer OWNER_BUILD_ONLY = FALSE; // TRUE = only the owner can use [Build]
string  FLAME      = "Flame";   // particle texture for the flash, if in the barrel
string  SMOKE      = "Smoke";   // particle texture for the smoke, if in the barrel

float   yaw;        // degrees, 0 = east (or the carriage's forward)
float   pitch;      // degrees above level
integer dlgChannel;
integer handle;
key     user;
float   lastShot;
float   menuAt;
integer listening;
integer smoking;

string Tex(string name)
{
    if (llGetInventoryType(name) == INVENTORY_TEXTURE) return name;
    return ""; // the plain particle
}

Flame()
{
    // Particles start at the muzzle: BURST_RADIUS = half the barrel, along its Z axis.
    llParticleSystem([
        PSYS_PART_FLAGS, PSYS_PART_INTERP_COLOR_MASK | PSYS_PART_INTERP_SCALE_MASK | PSYS_PART_EMISSIVE_MASK,
        PSYS_SRC_PATTERN, PSYS_SRC_PATTERN_ANGLE_CONE,
        PSYS_SRC_TEXTURE, Tex(FLAME),
        PSYS_SRC_ANGLE_BEGIN, 0.0, PSYS_SRC_ANGLE_END, 0.25,
        PSYS_SRC_BURST_RADIUS, llGetScale().z * 0.5,
        PSYS_SRC_BURST_PART_COUNT, 30, PSYS_SRC_BURST_RATE, 0.02,
        PSYS_SRC_BURST_SPEED_MIN, 4.0, PSYS_SRC_BURST_SPEED_MAX, 7.0,
        PSYS_SRC_MAX_AGE, 0.15, PSYS_PART_MAX_AGE, 0.35,
        PSYS_PART_START_COLOR, <1.0, 0.9, 0.4>, PSYS_PART_END_COLOR, <1.0, 0.25, 0.0>,
        PSYS_PART_START_ALPHA, 1.0, PSYS_PART_END_ALPHA, 0.0,
        PSYS_PART_START_SCALE, <0.6, 0.6, 0.0>, PSYS_PART_END_SCALE, <0.15, 0.15, 0.0>
    ]);
}

Smoke()
{
    llParticleSystem([
        PSYS_PART_FLAGS, PSYS_PART_INTERP_COLOR_MASK | PSYS_PART_INTERP_SCALE_MASK | PSYS_PART_WIND_MASK,
        PSYS_SRC_PATTERN, PSYS_SRC_PATTERN_ANGLE_CONE,
        PSYS_SRC_TEXTURE, Tex(SMOKE),
        PSYS_SRC_ANGLE_BEGIN, 0.0, PSYS_SRC_ANGLE_END, 0.6,
        PSYS_SRC_BURST_RADIUS, llGetScale().z * 0.5,
        PSYS_SRC_BURST_PART_COUNT, 12, PSYS_SRC_BURST_RATE, 0.05,
        PSYS_SRC_BURST_SPEED_MIN, 0.5, PSYS_SRC_BURST_SPEED_MAX, 2.0,
        PSYS_SRC_ACCEL, <0.0, 0.0, 0.4>,               // smoke drifts up
        PSYS_SRC_MAX_AGE, 1.0, PSYS_PART_MAX_AGE, 3.5,
        PSYS_PART_START_COLOR, <0.6, 0.6, 0.6>, PSYS_PART_END_COLOR, <0.35, 0.35, 0.35>,
        PSYS_PART_START_ALPHA, 0.7, PSYS_PART_END_ALPHA, 0.0,
        PSYS_PART_START_SCALE, <0.5, 0.5, 0.0>, PSYS_PART_END_SCALE, <2.5, 2.5, 0.0>
    ]);
    // A particle system stays on the prim and replays for viewers that arrive
    // later, so the timer clears it once the smoke is gone.
    smoking = TRUE;
    llSetTimerEvent(4.0);
}

rotation Aim()
{
    // Lay the cylinder's Z axis along X, tilt it up by pitch, then turn it by yaw.
    return llEuler2Rot(<0.0, PI_BY_TWO, 0.0>)
         * llEuler2Rot(<0.0, -pitch * DEG_TO_RAD, 0.0>)
         * llEuler2Rot(<0.0, 0.0, yaw * DEG_TO_RAD>);
}

Turn()
{
    if (pitch > MAX_PITCH) pitch = MAX_PITCH;
    if (pitch < MIN_PITCH) pitch = MIN_PITCH;
    while (yaw >= 360.0) yaw -= 360.0;
    while (yaw < 0.0) yaw += 360.0;
    if (llGetLinkNumber() > 1) llSetLocalRot(Aim()); // on a carriage
    else llSetRot(Aim());
}

Menu()
{
    // llDialog lays buttons out from the bottom row up.
    llDialog(user, "Cannon: turn " + (string)llRound(yaw) + "°, up " + (string)llRound(pitch) + "°",
        ["Left", "Down", "Right", "Build", "Up", "Fire!"], dlgChannel);
    menuAt = llGetTime();
    llSetTimerEvent(4.0); // the timer closes the listener if nobody presses anything
}

Fire()
{
    float now = llGetTime();
    if (now - lastShot < RELOAD) return;
    lastShot = now;
    if (llGetInventoryType(BALL) != INVENTORY_OBJECT)
    {
        llRegionSayTo(user, 0, "This cannon has no \"" + BALL + "\" in it.");
        return;
    }
    vector dir = llRot2Up(llGetRot()); // the barrel's Z axis, in the world
    vector muzzle = llGetPos() + dir * (llGetScale().z * 0.5 + 0.5);
    // Start parameter = speed, so the ball can launch itself if it was not physical.
    llRezObject(BALL, muzzle, dir * SPEED, llRotBetween(<1.0, 0.0, 0.0>, dir), (integer)SPEED);
    if (llGetInventoryNumber(INVENTORY_SOUND) > 0)
        llTriggerSound(llGetInventoryName(INVENTORY_SOUND, 0), 1.0);
    Flame();
    llSleep(0.2);
    Smoke();
}

default
{
    state_entry()
    {
        // Start from where the barrel points now.
        rotation r = llGetRot();
        if (llGetLinkNumber() > 1) r = llGetLocalRot();
        vector d = llRot2Up(r);
        pitch = llAsin(d.z) * RAD_TO_DEG;
        yaw = llAtan2(d.y, d.x) * RAD_TO_DEG;
        Turn();
        dlgChannel = -1000000 - (integer)llFrand(1000000000.0);
    }

    on_rez(integer p) { llResetScript(); }

    touch_start(integer n)
    {
        user = llDetectedKey(0);
        llListenRemove(handle);
        handle = llListen(dlgChannel, "", user, "");
        listening = TRUE;
        Menu();
    }

    listen(integer ch, string name, key id, string msg)
    {
        if (msg == "Up")         pitch += STEP;
        else if (msg == "Down")  pitch -= STEP;
        else if (msg == "Left")  yaw += STEP;
        else if (msg == "Right") yaw -= STEP;
        else if (msg == "Fire!") Fire();
        else if (msg == "Build")
        {
            if (OWNER_BUILD_ONLY && id != llGetOwner())
                llRegionSayTo(id, 0, "Only the owner can rebuild the castle.");
            else
            {
                llRegionSay(CHANNEL, "build");
                llRegionSayTo(id, 0, "Rebuilding the castle. Give it a couple of minutes.");
            }
        }
        if (msg != "Fire!" && msg != "Build") Turn();
        Menu();
    }

    timer()
    {
        float now = llGetTime();
        if (smoking && now - lastShot > 3.5) { smoking = FALSE; llParticleSystem([]); }
        if (listening && now - menuAt > 120.0) { listening = FALSE; llListenRemove(handle); }
        if (!smoking && !listening) llSetTimerEvent(0.0);
    }
}
