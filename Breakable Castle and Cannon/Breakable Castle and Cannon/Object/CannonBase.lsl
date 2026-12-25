// :SHOW:1
// :CATEGORY:Games
// :NAME:Breakable Castle and Cannon
// :AUTHOR:Ferd Frederix
// :KEYWORDS:castle cannon physics PhysX breakable DreamGrid
// :CREATED:2026-12-24 00:29:22
// :EDITED:2026-12-25  09:12:08
// :ID:1150
// :NUM:2145
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// A breakable castle tower of 125 linked stone blocks and a cannon that shoots it down.
// CastleBuilder builds the tower; hard hits knock blocks loose. Cannon has Up/Down/Left/Right/Fire!/Build menu.
// CastleRezzer rebuilds a finished castle in seconds. Needs a physics engine such as PhysX. See Castle_HowTo.
// :CODE:
// CannonBase.lsl - DreamGrid castle cannon, for a linked cannon (2026-12-23)
// Goes in the ROOT prim of a cannon made of several prims. One script runs it all:
//   - Left / Right turn the whole cannon.
//   - Forward / Back move the whole cannon the way it faces, always level.
//   - Up / Down tilt only the linked prim with "barrel" in its name.
// The barrel can be a prim or a mesh. It needs no script: take Cannon.lsl out of
// it, or it opens a menu of its own.
//
// Inventory of the root: this script and an object named "Cannonball"
// (a sphere with Cannonball.lsl in it). Optional: a sound (plays on Fire!), and
// particle textures named "Flame" and "Smoke".
// Optional: link a small transparent prim named "muzzle". The script puts it at
// the end of the barrel, and the flame and smoke come out of it. Without it they
// come from the barrel, but only if the barrel's own Z axis is its long axis.
//
// First time: stand right in front of the cannon, where it should shoot, and
// press [Set front]. The cannon keeps it in the root prim's description, so it
// survives a take, a script reset and a region restart. Do not edit that text.
//
// Touch any part: [Up] [Down] [Left] [Right] [Forward] [Back] [Fire!] [Build]
// ([Set front], owner only)
// [Build] tells the owner's castles (CastleBuilder.lsl) to clear and rebuild.

string  BALL       = "Cannonball";
integer CHANNEL    = -771234;   // same number as CastleBuilder and CastleBlock
float   SPEED      = 20.0;      // ball speed (m/s). Over ~25 a ball can pass through a 0.5 m block.
float   STEP       = 5.0;       // degrees per press
float   MOVE       = 0.5;       // meters per press of Forward or Back
float   MIN_PITCH  = -10.0;     // lowest aim (degrees above level)
float   MAX_PITCH  = 60.0;      // highest aim
float   RELOAD     = 1.0;       // seconds between shots
float   CLEAR      = 0.5;       // the ball starts this far past the end of the barrel (m)
integer OWNER_BUILD_ONLY = FALSE; // TRUE = only the owner can use [Build]
string  FLAME      = "Flame";   // particle texture for the flash, if in the root
string  SMOKE      = "Smoke";   // particle texture for the smoke, if in the root

integer barrel;     // link number, 0 = none
integer muzzle;     // link number, 0 = none
vector  front;      // which way the barrel shoots, in the barrel's own axes; zero = not set
integer dlgChannel;
integer handle;
key     user;
float   lastShot;
float   menuAt;
integer listening;
integer smoking;

FindParts()
{
    barrel = 0;
    muzzle = 0;
    integer i;
    for (i = llGetNumberOfPrims(); i > 1; --i)
    {
        string name = llToLower(llGetLinkName(i));
        if (llSubStringIndex(name, "muzzle") >= 0) muzzle = i;
        else if (llSubStringIndex(name, "barrel") >= 0) barrel = i;
    }
}

Load()
{
    // The front is kept in the description. Any other text there reads as zero: not set.
    front = (vector)llGetObjectDesc();
    if (front != ZERO_VECTOR) front = llVecNorm(front);
    PlaceMuzzle();
}

integer Ready()
{
    if (!barrel)
    {
        llRegionSayTo(user, 0, "Link a prim named \"barrel\" to this cannon first.");
        return FALSE;
    }
    if (front == ZERO_VECTOR)
    {
        llRegionSayTo(user, 0, "The owner must stand in front of the cannon, where it should shoot, and press [Set front] once.");
        return FALSE;
    }
    return TRUE;
}

rotation BarrelRot()  // in the world
{
    return llList2Rot(llGetLinkPrimitiveParams(barrel, [PRIM_ROT_LOCAL]), 0) * llGetRot();
}

float HalfLength()    // from the middle of the barrel to its end
{
    vector s = llList2Vector(llGetLinkPrimitiveParams(barrel, [PRIM_SIZE]), 0);
    return 0.5 * (llFabs(front.x) * s.x + llFabs(front.y) * s.y + llFabs(front.z) * s.z);
}

PlaceMuzzle()
{
    if (!muzzle || !barrel || front == ZERO_VECTOR) return;
    list p = llGetLinkPrimitiveParams(barrel, [PRIM_POS_LOCAL, PRIM_ROT_LOCAL]);
    vector dir = front * llList2Rot(p, 1);
    llSetLinkPrimitiveParamsFast(muzzle, [
        PRIM_POS_LOCAL, llList2Vector(p, 0) + dir * HalfLength(),
        PRIM_ROT_LOCAL, llRotBetween(<0.0, 0.0, 1.0>, dir)]); // its Z axis along the shot
}

SetFront(key id)
{
    if (!barrel) { Ready(); return; }
    list b = llGetLinkPrimitiveParams(barrel, [PRIM_POSITION]);
    vector d = llList2Vector(llGetObjectDetails(id, [OBJECT_POS]), 0) - llList2Vector(b, 0);
    d.z = 0.0;
    if (llVecMag(d) < 0.5) { llRegionSayTo(id, 0, "Stand a few metres in front of the cannon."); return; }
    d = llVecNorm(d) / BarrelRot(); // now in the barrel's own axes

    // Nobody stands exactly in line: snap to the barrel's nearest axis if it is close (25 degrees).
    list axes = [<1.0, 0.0, 0.0>, <-1.0, 0.0, 0.0>, <0.0, 1.0, 0.0>, <0.0, -1.0, 0.0>, <0.0, 0.0, 1.0>, <0.0, 0.0, -1.0>];
    integer i;
    for (i = 0; i < 6; ++i)
    {
        vector a = llList2Vector(axes, i);
        if (d * a > 0.906) { d = a; i = 6; }
    }
    front = d;
    llSetObjectDesc((string)front);
    PlaceMuzzle();
    llRegionSayTo(id, 0, "Front set. The cannon shoots toward you now, so step aside!");
}

float Pitch()         // degrees above level
{
    vector d = front * BarrelRot();
    if (d.z > 1.0) d.z = 1.0;
    if (d.z < -1.0) d.z = -1.0;
    return llAsin(d.z) * RAD_TO_DEG;
}

Tilt(float step)
{
    if (!Ready()) return;
    float now = Pitch();
    float want = now + step;
    if (want > MAX_PITCH) want = MAX_PITCH;
    if (want < MIN_PITCH) want = MIN_PITCH;

    // Turn the barrel about the level line across it, then back to the root's axes.
    rotation r = BarrelRot();
    vector d = front * r;
    vector across = llVecNorm(<d.x, d.y, 0.0> % <0.0, 0.0, 1.0>);
    r = r * llAxisAngle2Rot(across, (want - now) * DEG_TO_RAD);
    llSetLinkPrimitiveParamsFast(barrel, [PRIM_ROT_LOCAL, r / llGetRot()]);
    PlaceMuzzle();
}

TurnBase(float step)
{
    // About the world's up axis, so it stays level however the root prim was made.
    llSetLinkPrimitiveParamsFast(LINK_ROOT, [PRIM_ROTATION, llGetRot() * llEuler2Rot(<0.0, 0.0, step * DEG_TO_RAD>)]);
}

MoveBase(float dist)
{
    // The way it shoots, or the root's own +X if the front is not set yet.
    vector d = <1.0, 0.0, 0.0> * llGetRot();
    if (barrel && front != ZERO_VECTOR) d = front * BarrelRot();
    d.z = 0.0; // stay level, however the barrel is tilted
    if (llVecMag(d) < 0.01) return;
    llSetLinkPrimitiveParamsFast(LINK_ROOT, [PRIM_POSITION, llGetPos() + llVecNorm(d) * dist]);
}

string Tex(string name)
{
    if (llGetInventoryType(name) == INVENTORY_TEXTURE) return name;
    return ""; // the plain particle
}

integer FxLink()      // the prim that makes the flame and smoke, 0 = none
{
    if (muzzle) return muzzle;
    if (llFabs(front.z) > 0.99) return barrel; // a particle cone always follows a prim's Z axis
    return 0;
}

list Cone(float width)
{
    float radius = 0.0;
    float from = 0.0;
    float to = width;
    if (!muzzle)
    {
        radius = HalfLength();                              // start at the end of the barrel
        if (front.z < 0.0) { from = PI - width; to = PI; }  // it shoots along -Z
    }
    return [PSYS_SRC_PATTERN, PSYS_SRC_PATTERN_ANGLE_CONE,
        PSYS_SRC_ANGLE_BEGIN, from, PSYS_SRC_ANGLE_END, to, PSYS_SRC_BURST_RADIUS, radius];
}

Flame()
{
    llLinkParticleSystem(FxLink(), Cone(0.25) + [
        PSYS_PART_FLAGS, PSYS_PART_INTERP_COLOR_MASK | PSYS_PART_INTERP_SCALE_MASK | PSYS_PART_EMISSIVE_MASK,
        PSYS_SRC_TEXTURE, Tex(FLAME),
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
    llLinkParticleSystem(FxLink(), Cone(0.6) + [
        PSYS_PART_FLAGS, PSYS_PART_INTERP_COLOR_MASK | PSYS_PART_INTERP_SCALE_MASK | PSYS_PART_WIND_MASK,
        PSYS_SRC_TEXTURE, Tex(SMOKE),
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

Fire()
{
    if (!Ready()) return;
    float now = llGetTime();
    if (now - lastShot < RELOAD) return;
    lastShot = now;
    if (llGetInventoryType(BALL) != INVENTORY_OBJECT)
    {
        llRegionSayTo(user, 0, "This cannon has no \"" + BALL + "\" in its root prim.");
        return;
    }
    vector dir = llVecNorm(front * BarrelRot());
    vector pos = llList2Vector(llGetLinkPrimitiveParams(barrel, [PRIM_POSITION]), 0);
    // Start parameter = speed: the ball launches itself along its X axis.
    llRezObject(BALL, pos + dir * (HalfLength() + CLEAR), dir * SPEED,
        llRotBetween(<1.0, 0.0, 0.0>, dir), (integer)SPEED);
    if (llGetInventoryNumber(INVENTORY_SOUND) > 0)
        llTriggerSound(llGetInventoryName(INVENTORY_SOUND, 0), 1.0);
    if (FxLink())
    {
        Flame();
        llSleep(0.2);
        Smoke();
    }
}

Menu()
{
    string text = "Cannon";
    if (barrel && front != ZERO_VECTOR) text += ": up " + (string)llRound(Pitch()) + "°";
    // llDialog lays buttons out from the bottom row up.
    list buttons = ["Left", "Down", "Right", "Build", "Up", "Fire!", "Forward", "Back"];
    if (user == llGetOwner())
    {
        buttons += ["Set front"];
        text += "\nSet front: stand where it should shoot, then press.";
    }
    llDialog(user, text, buttons, dlgChannel);
    menuAt = llGetTime();
    llSetTimerEvent(4.0); // the timer closes the listener if nobody presses anything
}

default
{
    state_entry()
    {
        FindParts();
        Load();
        dlgChannel = -1000000 - (integer)llFrand(1000000000.0);
        if (!barrel) llOwnerSay("Link a prim named \"barrel\" to this cannon.");
        else if (front == ZERO_VECTOR)
            llOwnerSay("Stand in front of the cannon, where it should shoot, touch it and press [Set front].");
    }

    on_rez(integer p) { llResetScript(); }

    changed(integer c)
    {
        if (c & (CHANGED_LINK | CHANGED_REGION_START))
        {
            FindParts();
            Load();
        }
    }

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
        if (msg == "Up")         Tilt(STEP);
        else if (msg == "Down")  Tilt(-STEP);
        else if (msg == "Left")  TurnBase(STEP);
        else if (msg == "Right") TurnBase(-STEP);
        else if (msg == "Forward") MoveBase(MOVE);
        else if (msg == "Back")  MoveBase(-MOVE);
        else if (msg == "Fire!") Fire();
        else if (msg == "Set front")
        {
            if (id == llGetOwner()) SetFront(id);
        }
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
        Menu();
    }

    timer()
    {
        float now = llGetTime();
        if (smoking && now - lastShot > 3.5)
        {
            smoking = FALSE;
            if (muzzle) llLinkParticleSystem(muzzle, []);
            if (barrel) llLinkParticleSystem(barrel, []);
        }
        if (listening && now - menuAt > 120.0) { listening = FALSE; llListenRemove(handle); }
        if (!smoking && !listening) llSetTimerEvent(0.0);
    }
}
