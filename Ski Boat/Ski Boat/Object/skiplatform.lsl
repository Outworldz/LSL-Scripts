// :SHOW:1
// :CATEGORY:Boat
// :NAME:Ski Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat ski water ski tow rope HUD vehicle physics PhysX DreamGrid
// :CREATED:2026-12-24 19:10:36
// :EDITED:2026-12-25  09:12:17
// :ID:1187
// :NUM:2157
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat that tows a water skier. With no driver aboard, the skier drives the boat from a HUD.
// In the boat: boat (root prim), drivers seat (seat prim), ski rope from boat (stern prim), and the Ski Platform object in its Contents.
// In the Ski Platform: skiplatform, ski menu, one ski animation, the tow handle and the HUD.
// In the tow handle: handle. In the HUD root prim: ski hud. The boat also needs a sound named Engine and an animation named sDrive.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
// Breakwater Blue Ski Boat - Ski Platform
// Goes in the platform: one box prim, X axis pointing forward.
// Also in the platform: "ski menu.txt", one animation (any name) and the ski handle.
// The boat rezzes it. Rezzed by hand it just sits there, so it can be edited.

integer gDebug = FALSE;     // TRUE = chat the DEBUG() messages

float   MASS       = 500.0;
float   ROPE       = 15.0;  // meters behind the boat, center to center
float   PULL       = 0.8;   // how hard it closes the gap, higher = stiffer rope
float   MAX_SPEED  = 60.0;  // meters per second
float   SIT_HEIGHT = 0.5;   // skier's height above the top of the platform
float   SINK       = 0.05;  // meters of the platform that sit under the water
float   TICK       = 0.2;   // seconds between steering corrections
float   IDLE_TICK  = 5.0;   // seconds between checks when nobody is on it

// Link messages to and from "ski menu.txt"
integer LINK_SKIER   = 101; // to the menu: key = skier, NULL_KEY = nobody
integer LINK_MENU    = 102; // to the menu: "1" = show it, "0" = there is a driver
integer LINK_COMMAND = 103; // from the menu: the button that was clicked

integer gChannel;           // private channel shared with the boat, 0 = rezzed by hand
integer gListen;
key     gBoat;
string  gAnimation;         // the animation in the platform, whatever its name
key     gRider;             // the person to seat
key     gSkier;             // the person on it now
integer gWaitSit;           // checks left before telling the rider to sit by hand
integer gReplay;            // ticks left before the animation is played again
integer gLost;              // checks in a row without a boat

DEBUG(string text)
{
    if (gDebug) llOwnerSay(text);
}

float Heading(vector v)
{
    return llAtan2(v.y, v.x);
}

// Bring an angle into -PI to PI
float Wrap(float a)
{
    while (a > PI) a -= TWO_PI;
    while (a < -PI) a += TWO_PI;
    return a;
}

SetMass()
{
    vector size = llGetScale();
    float density = MASS / (size.x * size.y * size.z);
    if (density < 1.0) density = 1.0;
    if (density > 22587.0) density = 22587.0;
    llSetPhysicsMaterial(DENSITY, 1.0, 0.5, 0.5, density);
}

SetVehicle()
{
    vector size = llGetScale();

    llSetVehicleType(VEHICLE_TYPE_BOAT);

    // The motor holds the speed we ask for and brakes when we ask for 0
    llSetVehicleFloatParam(VEHICLE_LINEAR_MOTOR_TIMESCALE, 0.2);
    llSetVehicleFloatParam(VEHICLE_LINEAR_MOTOR_DECAY_TIMESCALE, 2.0);
    llSetVehicleVectorParam(VEHICLE_LINEAR_FRICTION_TIMESCALE, <2.0, 2.0, 2.0>);

    llSetVehicleFloatParam(VEHICLE_ANGULAR_MOTOR_TIMESCALE, 0.2);
    llSetVehicleFloatParam(VEHICLE_ANGULAR_MOTOR_DECAY_TIMESCALE, 0.3);
    llSetVehicleVectorParam(VEHICLE_ANGULAR_FRICTION_TIMESCALE, <0.5, 0.5, 0.5>);

    llSetVehicleFloatParam(VEHICLE_LINEAR_DEFLECTION_EFFICIENCY, 0.0);
    llSetVehicleFloatParam(VEHICLE_ANGULAR_DEFLECTION_EFFICIENCY, 0.0);
    llSetVehicleFloatParam(VEHICLE_BANKING_EFFICIENCY, 0.0);

    // Stay upright, but lean with the waves
    llSetVehicleFloatParam(VEHICLE_VERTICAL_ATTRACTION_EFFICIENCY, 0.8);
    llSetVehicleFloatParam(VEHICLE_VERTICAL_ATTRACTION_TIMESCALE, 1.0);

    // Float. The 0.21 is an offset the physics engine takes off every hover height.
    llSetVehicleFloatParam(VEHICLE_HOVER_HEIGHT, size.z / 2 - SINK - 0.21);
    llSetVehicleFloatParam(VEHICLE_HOVER_EFFICIENCY, 0.5);
    llSetVehicleFloatParam(VEHICLE_HOVER_TIMESCALE, 1.0);
    llSetVehicleFloatParam(VEHICLE_BUOYANCY, 1.0);
    llRemoveVehicleFlags(VEHICLE_FLAG_HOVER_TERRAIN_ONLY
        | VEHICLE_FLAG_HOVER_GLOBAL_HEIGHT
        | VEHICLE_FLAG_LIMIT_ROLL_ONLY);
    llSetVehicleFlags(VEHICLE_FLAG_HOVER_WATER_ONLY
        | VEHICLE_FLAG_HOVER_UP_ONLY
        | VEHICLE_FLAG_NO_DEFLECTION_UP
        | VEHICLE_FLAG_LIMIT_MOTOR_UP);
}

StopMotors()
{
    llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, ZERO_VECTOR);
    llSetVehicleVectorParam(VEHICLE_ANGULAR_MOTOR_DIRECTION, ZERO_VECTOR);
}

// Before anyone is on it: face the boat, one rope length behind it
LineUp()
{
    list d = llGetObjectDetails(gBoat, [OBJECT_POS, OBJECT_ROT]);
    if (llGetListLength(d) < 2) return;

    vector boat = llList2Vector(d, 0);
    vector fwd = llRot2Fwd(llList2Rot(d, 1));
    fwd.z = 0;
    fwd = llVecNorm(fwd);

    vector size = llGetScale();
    vector pos = llGetPos();
    vector spot = boat - fwd * ROPE;
    float water = llWater(ZERO_VECTOR);
    spot.z = water + size.z / 2 - SINK;

    // Only if there is open water there; otherwise stay where the boat put us
    vector region = osGetRegionSize();
    if (spot.x > 2 && spot.y > 2 && spot.x < region.x - 2 && spot.y < region.y - 2)
    {
        if (llGround(<spot.x - pos.x, spot.y - pos.y, 0>) < water - 0.5)
            llSetRegionPos(spot);
    }
    llSetRot(llAxisAngle2Rot(<0,0,1>, Heading(boat - llGetPos())));
}

// Ours first, then stop the sit, so there is never a gap for the sit to fill
PlayAnimation()
{
    llStartAnimation(gAnimation);
    llStopAnimation("sit");
}

SkierOn(key avatar)
{
    gSkier = avatar;
    gWaitSit = 0;
    gLost = 0;
    SetMass();
    SetVehicle();
    llSetStatus(STATUS_PHYSICS, TRUE);
    llSetTimerEvent(TICK);
    llMessageLinked(LINK_THIS, LINK_SKIER, "", gSkier);
    if (gChannel) llRegionSay(gChannel, "SIT|" + (string)gSkier);
    llRequestPermissions(gSkier, PERMISSION_TRIGGER_ANIMATION);
}

SkierOff()
{
    key old = gSkier;
    gSkier = NULL_KEY;
    gReplay = 0;
    StopMotors();
    llSetTimerEvent(IDLE_TICK);
    llMessageLinked(LINK_THIS, LINK_SKIER, "", NULL_KEY);
    if (gChannel) llRegionSay(gChannel, "STAND");
    if (llGetPermissionsKey() == old && llGetAgentSize(old) != ZERO_VECTOR)
        if (gAnimation != "") llStopAnimation(gAnimation);
}

// Turn to the boat and keep the rope tight. It never backs up: a slack rope just waits.
Follow()
{
    list d = llGetObjectDetails(gBoat, [OBJECT_POS, OBJECT_VELOCITY]);
    if (llGetListLength(d) < 2)
    {
        StopMotors();
        ++gLost;
        if (gLost * TICK > 5.0) llDie();    // the boat is gone
        return;
    }
    gLost = 0;

    vector to = llList2Vector(d, 0) - llGetPos();
    to.z = 0;
    float distance = llVecMag(to);
    if (distance < 0.1) return;

    float gap = distance - ROPE;
    if (gap > 20.0) gap = 20.0;     // far behind: catch up, but not like a rocket

    float turn = Wrap(Heading(to) - Heading(llRot2Fwd(llGetRot())));

    // The boat's speed along the rope, plus some to close the gap
    float speed = llList2Vector(d, 1) * llVecNorm(to) + gap * PULL;
    if (speed > MAX_SPEED) speed = MAX_SPEED;
    speed = speed * llCos(turn);    // face the boat first, then go
    if (speed < 0.0 || llFabs(turn) > PI_BY_TWO) speed = 0.0;

    // 1.1 makes up for the water friction
    llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, <speed * 1.1, 0, 0>);

    float spin = turn * 2.5;
    if (spin > 3.0) spin = 3.0;
    if (spin < -3.0) spin = -3.0;
    llSetVehicleVectorParam(VEHICLE_ANGULAR_MOTOR_DIRECTION, <0, 0, spin>);
}

Init(integer channel)
{
    gChannel = channel;
    gBoat = NULL_KEY;
    gRider = NULL_KEY;
    gSkier = NULL_KEY;
    gWaitSit = 0;
    gLost = 0;
    llSetTimerEvent(0);
    llSetStatus(STATUS_PHYSICS, FALSE);
    llSetVehicleType(VEHICLE_TYPE_NONE);

    vector size = llGetScale();
    llSitTarget(<0, 0, size.z / 2 + SIT_HEIGHT>, ZERO_ROTATION);
    llSetSitText("Ski");
    llMessageLinked(LINK_THIS, LINK_SKIER, "", NULL_KEY);

    if (gListen) llListenRemove(gListen);
    gListen = 0;
    DEBUG("Platform started, channel " + (string)gChannel);
    if (gChannel)
    {
        gListen = llListen(gChannel, "", NULL_KEY, "");
        llSetTimerEvent(2.0);
        llRegionSay(gChannel, "Uuid");      // ask the boat who it is
    }
}

default
{
    state_entry()
    {
        // on_rez may come before or after this. If it came first, keep its channel.
        if (gChannel == 0) Init(llGetStartParameter());
    }

    on_rez(integer channel)
    {
        Init(channel);
    }

    listen(integer channel, string name, key id, string message)
    {
        if (llGetOwnerKey(id) != llGetOwner()) return;

        list data = llParseStringKeepNulls(message, ["|"], []);
        string command = llList2String(data, 0);

        if (command == "BOAT")              // BOAT|boat|person to seat
        {
            integer first = (gBoat == NULL_KEY);
            gBoat = llList2Key(data, 1);
            gLost = 0;
            DEBUG("Boat is " + (string)gBoat);

            if (gSkier != NULL_KEY)         // the boat's script restarted during a ride
            {
                llRegionSay(gChannel, "SIT|" + (string)gSkier);
                return;
            }
            if (!first)
            {
                llRegionSay(gChannel, "HERE");
                return;
            }

            LineUp();
            gRider = llList2Key(data, 2);
            if (gRider != NULL_KEY)
            {
                gWaitSit = 2;
                llSetTimerEvent(2.0);
                DEBUG("Seating " + llKey2Name(gRider));
                osForceOtherSit(gRider);    // last: if it is refused, this event ends here
            }
            else llSetTimerEvent(IDLE_TICK);
        }
        else if (command == "MENU")
        {
            llMessageLinked(LINK_THIS, LINK_MENU, llList2String(data, 1), gSkier);
        }
        else if (command == "DIE")
        {
            if (gSkier == NULL_KEY) llDie();
        }
    }

    link_message(integer link, integer number, string text, key id)
    {
        // Left, Right, Faster, Slower and Stop go to the boat as they are
        if (number == LINK_COMMAND && gChannel) llRegionSay(gChannel, text);
    }

    changed(integer what)
    {
        if (what & (CHANGED_LINK | CHANGED_REGION_START))
        {
            key avatar = llAvatarOnSitTarget();
            if (avatar != gSkier)
            {
                if (gSkier != NULL_KEY) SkierOff();
                if (avatar != NULL_KEY) SkierOn(avatar);
            }
        }
    }

    run_time_permissions(integer perm)
    {
        if (perm & PERMISSION_TRIGGER_ANIMATION)
        {
            gAnimation = llGetInventoryName(INVENTORY_ANIMATION, 0);
            if (gAnimation != "")
            {
                PlayAnimation();
                gReplay = 5;        // and again in a second, in case the sit started late
            }
            else
                llOwnerSay("Put the ski animation in the ski platform.");
        }
    }

    timer()
    {
        if (gSkier != NULL_KEY)
        {
            if (gReplay)
            {
                --gReplay;
                if (gReplay == 0)
                {
                    llStopAnimation(gAnimation);    // the last one started wins
                    PlayAnimation();
                }
            }
            if (gBoat != NULL_KEY) Follow();
            return;
        }
        if (gBoat == NULL_KEY)              // no answer yet, ask again
        {
            ++gLost;
            if (gLost > 15) llDie();        // 30 seconds, nobody there
            DEBUG("No answer from the boat, asking again");
            llRegionSay(gChannel, "Uuid");
            return;
        }
        if (gWaitSit)
        {
            --gWaitSit;
            if (gWaitSit == 0)
            {
                llRegionSayTo(gRider, 0, "Your ski platform is behind the boat. Right-click it and choose Ski (or Sit).");
                llSetTimerEvent(IDLE_TICK);
            }
            return;
        }
        // Empty and waiting. If the boat is gone, so are we.
        if (llGetListLength(llGetObjectDetails(gBoat, [OBJECT_POS])) == 0)
        {
            ++gLost;
            if (gLost > 2) llDie();
        }
        else gLost = 0;
    }
}
