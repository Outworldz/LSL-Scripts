// :SHOW:1
// :CATEGORY:Boat
// :NAME:Ski Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat ski water ski tow rope HUD vehicle physics PhysX DreamGrid
// :CREATED:2026-12-24 18:47:16
// :EDITED:2026-12-25  09:12:17
// :ID:1187
// :NUM:2151
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat that tows a water skier. With no driver aboard, the skier drives the boat from a HUD.
// In the boat: boat (root prim), drivers seat (seat prim), ski rope from boat (stern prim), and the Ski Platform object in its Contents.
// In the Ski Platform: skiplatform, ski menu, one ski animation, the tow handle and the HUD.
// In the tow handle: handle. In the HUD root prim: ski hud. The boat also needs a sound named Engine and an animation named sDrive.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
// PhysX boat script by Outworldz.com
// Based in part on TSim Jet Ski V1.02 by Thomas Ringate, licensed under the GPLv2.
// http://forums.osgrid.org/viewtopic.php?f=5&t=5486
// Changed by Outworldz.com, 2026. This script is also licensed under the GPLv2.

integer gDebug = FALSE;     // TRUE = chat the DEBUG() messages
integer gNoMotor = FALSE;   // TRUE = controls work but the motors stay off, for testing

// Parked boat limits. Up and down is never limited, so the boat can ride the waves.
float MAX_DRIFT = 1.0;      // meters from startPos before it is put back
float MAX_TURN  = 15.0;     // degrees of heading before it is turned back
float MAX_TIP   = 45.0;     // degrees of lean before it is set upright
float CHECK_TIME = 5.0;     // seconds between checks

//==== G L O B A L   V A R I A B L E   D E C L A R A T I O N ====
vector startPos;            // where the boat is parked
rotation startRot;          // how it was turned when it was parked
integer xlimit;
integer ylimit;
key         gAgent;
integer     gRun;     //ENGINE RUNNING
string      gDrivingAnim = "drive forward";
string      gReverseAnim = "drive reverse";
string      gSitMessage = "Lets Ride";
float       gVerticalThrust=10.0;
integer     gGear;
float       gGearPower;
float       gReversePower = -5;  
float       gTurnRatio;
integer     numGears;
string      animation;
list gGearPowerList = [ 5, 25, 40, 65, 85, 120 ];
list gTurnRatioList = [ 1, 1, 1, 1, 1, 1 ];
//==== E N D   G L O B A L   V A R I A B L E   D E C L A R A T I O N ====

//==== S K I   P L A T F O R M ====
string  SKI_PLATFORM = "Ski Platform";  // name of the platform in the boat's Contents
float   REZ_BACK  = 9.0;    // meters behind the boat it is rezzed, 10 is the most LSL allows
float   SKI_TURN  = 15.0;   // degrees for one click of Left or Right
float   SKI_TICK  = 0.25;   // seconds between corrections while the skier drives
float   SKI_EASE  = 4.0;    // most the motor power may change in one tick, so the rope can keep up
float   SKI_EDGE  = 15.0;   // meters from the region edge where the boat turns back
integer SKI_LINK  = -827462;    // link message to the rope script: who is skiing

integer gSkiChannel;        // private channel, made from the boat's own UUID
integer gRezWait;           // no second platform before this time
key     gPlatform;
key     gRider;             // who clicked the boat, to be seated on the platform
key     gSkier;             // who is on the platform
integer gSki;               // TRUE = the skier is driving
integer gSkiGear = -1;      // -1 = stopped
float   gSkiPower;          // motor power now
float   gHeading;           // where the skier wants to go, radians
integer gSkiIdle;           // ticks since the skier stopped
integer gSkiEdge;           // TRUE = turning back from the region edge
vector  gRegion;
//==== E N D   S K I   P L A T F O R M ====

DEBUG(string text)
{
    if (gDebug) llSay(0, text);
}

// Remember this place and heading as the parking spot
SavePlace()
{
    startPos = llGetPos();
    startRot = llGetRot();
    DEBUG("Parked at " + (string)startPos);
}

// llSetRot does nothing on a physical object, so physics goes off for a moment
TurnTo(rotation rot)
{
   // integer physical = llGetStatus(STATUS_PHYSICS);
   // if (physical) llSetStatus(STATUS_PHYSICS, FALSE);
   // llSetRot(rot);
   // if (physical) llSetStatus(STATUS_PHYSICS, TRUE);
}



init_engine(){
    gRun = 0;
    numGears = llGetListLength( gGearPowerList );

    llSetSitText(gSitMessage);
    vector gSitTarget_Rot = llRot2Euler( llGetRootRotation() ); // SIT TARGET IS BASED ON VEHICLE'S ROTATION.
    llSitTarget(<0,0,0>, <0,0,0,1>);
  
}

gearshift()
{
    gGearPower = llList2Float(gGearPowerList, gGear);  
    llSay(0, "Speed = " + (string)( gGear+1 ) );
}

init_followCam()
{
    llSetCameraParams([
                       CAMERA_ACTIVE, 1,                 // 0=INACTIVE  1=ACTIVE
                       CAMERA_BEHINDNESS_ANGLE, 2.5,     // (0 to 180) DEGREES
                       CAMERA_BEHINDNESS_LAG, 0.3,       // (0 to 3) SECONDS
                       CAMERA_DISTANCE, 15.0,             // ( 0.5 to 10) METERS
                       CAMERA_PITCH, 12.0,                // (-45 to 80) DEGREES
                       CAMERA_POSITION_LOCKED, FALSE,    // (TRUE or FALSE)
                       CAMERA_POSITION_LAG, 0.0,         // (0 to 3) SECONDS
                       CAMERA_POSITION_THRESHOLD, 0.0,   // (0 to 4) METERS
                       CAMERA_FOCUS_LOCKED, FALSE,       // (TRUE or FALSE)
                       CAMERA_FOCUS_LAG, 0.0,           // (0 to 3) SECONDS
                       CAMERA_FOCUS_THRESHOLD, 0.0,      // (0 to 4) METERS
                       CAMERA_FOCUS_OFFSET, <-5, 0, 0>   // <-10,-10,-10> to <10,10,10> METERS
                      ]);
    llForceMouselook(FALSE);
}

set_engine()
{
//    llSetVehicleType(VEHICLE_TYPE_AIRPLANE);
    llSetVehicleType(VEHICLE_TYPE_BOAT);
    
// default rotation of local frame
//llSetVehicleRotationParam( VEHICLE_REFERENCE_FRAME, <0, 0, 0, 1> );  // lsl default
    llSetVehicleRotationParam(VEHICLE_REFERENCE_FRAME, <0.00000, 0.00000, 0.00000, 0.00000>); // <0.00000, 0.00000, 0.00000, 0.00000>
    
// linear motor wins after about five seconds, decays after about a minute 
//llSetVehicleVectorParam( VEHICLE_LINEAR_MOTOR_DIRECTION, <0, 0, 0> );  // lsl default
//llSetVehicleFloatParam( VEHICLE_LINEAR_MOTOR_TIMESCALE, 5 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_LINEAR_MOTOR_DECAY_TIMESCALE, 60 );  // lsl default
    llSetVehicleFloatParam(VEHICLE_LINEAR_MOTOR_TIMESCALE, 0.90);  // 0.90)
    llSetVehicleFloatParam(VEHICLE_LINEAR_MOTOR_DECAY_TIMESCALE, 1.0); //  0.10
    
// least for forward-back, most friction for up-down   ( matched lsl gives much slower control response )
//llSetVehicleVectorParam( VEHICLE_LINEAR_FRICTION_TIMESCALE, <10, 3, 2> );  // lsl default
    llSetVehicleVectorParam(VEHICLE_LINEAR_FRICTION_TIMESCALE, <1.0,1.0,1.0> );  // <1.0,1.0,1.0>
    
// uniform angular friction (setting it as a scalar rather than a vector)  ( matched lsl gives a compile error )
//llSetVehicleFloatParam( VEHICLE_ANGULAR_FRICTION_TIMESCALE, 10 );  // 
    llSetVehicleVectorParam(VEHICLE_ANGULAR_FRICTION_TIMESCALE, <1.0,1000.0,1000.0> );  // <1.0,1000.0,1000.0>

// agular motor wins after four seconds, decays in same amount of time   ( matched lsl turning almost non existent )
//llSetVehicleVectorParam( VEHICLE_ANGULAR_MOTOR_DIRECTION, <0, 0, 0> );  // lsl default
//llSetVehicleFloatParam( VEHICLE_ANGULAR_MOTOR_TIMESCALE, 4 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_ANGULAR_MOTOR_DECAY_TIMESCALE, 4 );
    llSetVehicleFloatParam(VEHICLE_ANGULAR_MOTOR_TIMESCALE, 0.20);  // 0.20
    llSetVehicleFloatParam(VEHICLE_ANGULAR_MOTOR_DECAY_TIMESCALE, 0.10);  // 0.10
    
// halfway linear deflection with timescale of 3 seconds  ( matched lsl turning is slower )
//llSetVehicleFloatParam( VEHICLE_LINEAR_DEFLECTION_EFFICIENCY, 0.5 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_LINEAR_DEFLECTION_TIMESCALE, 3 );  // lsl default
    llSetVehicleFloatParam(VEHICLE_LINEAR_DEFLECTION_EFFICIENCY, 0.10);  // 0.10
    llSetVehicleFloatParam(VEHICLE_LINEAR_DEFLECTION_TIMESCALE, 10.00);  // 10.00
    
// angular deflection ( matched lsl without any visable change )
//llSetVehicleFloatParam( VEHICLE_ANGULAR_DEFLECTION_EFFICIENCY, 0.5 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_ANGULAR_DEFLECTION_TIMESCALE, 5 );  // lsl default
    llSetVehicleFloatParam(VEHICLE_ANGULAR_DEFLECTION_EFFICIENCY, 0.10); // 0.10
    llSetVehicleFloatParam(VEHICLE_ANGULAR_DEFLECTION_TIMESCALE, 10.00); // 10.00
    
// somewhat bounscy vertical attractor ( changing gives very bad results )
//llSetVehicleFloatParam( VEHICLE_VERTICAL_ATTRACTION_EFFICIENCY, 0.5 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_VERTICAL_ATTRACTION_TIMESCALE, 5 );  // lsl default
    llSetVehicleFloatParam(VEHICLE_VERTICAL_ATTRACTION_EFFICIENCY, 0.5);  // 3.00
    llSetVehicleFloatParam(VEHICLE_VERTICAL_ATTRACTION_TIMESCALE, 2.00);  // 2.00
    
// hover ( matched lsl without any visable change )
//llSetVehicleFloatParam( VEHICLE_HOVER_HEIGHT, 0 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_HOVER_EFFICIENCY, 0.5 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_HOVER_TIMESCALE, 2.0 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_BUOYANCY, 1 );  // lsl default
    llSetVehicleFloatParam(VEHICLE_HOVER_HEIGHT, 0.1 );  // 0.0 
    llSetVehicleFloatParam(VEHICLE_HOVER_EFFICIENCY, 0.5 );  // 0.0
    llSetVehicleFloatParam(VEHICLE_HOVER_TIMESCALE, 250.0 );  // 0.0
    llSetVehicleFloatParam(VEHICLE_BUOYANCY, 1.0 );  // 1.0
    
// weak negative damped banking  ( matched lsl without any visable change )
//llSetVehicleFloatParam( VEHICLE_BANKING_EFFICIENCY, -0.3 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_BANKING_MIX, 0.8 );  // lsl default
//llSetVehicleFloatParam( VEHICLE_BANKING_TIMESCALE, 1 );  // lsl default
    llSetVehicleFloatParam( VEHICLE_BANKING_EFFICIENCY, 1.0 );  // 1.0
    llSetVehicleFloatParam( VEHICLE_BANKING_MIX, 1.0 );  // 1.0
    llSetVehicleFloatParam( VEHICLE_BANKING_TIMESCALE, 0.5 );  // 0.5
// remove these flags
    llRemoveVehicleFlags( VEHICLE_FLAG_HOVER_TERRAIN_ONLY
        | VEHICLE_FLAG_LIMIT_ROLL_ONLY
        | VEHICLE_FLAG_HOVER_GLOBAL_HEIGHT);
// set these flags
    llSetVehicleFlags( VEHICLE_FLAG_NO_DEFLECTION_UP
        | VEHICLE_FLAG_HOVER_WATER_ONLY
        | VEHICLE_FLAG_HOVER_UP_ONLY
        | VEHICLE_FLAG_LIMIT_MOTOR_UP );
}

//==== S K I   P L A T F O R M ====

SkiSay(string text)         // to the platform
{
    llRegionSay(gSkiChannel, text);
}

SkiTell(string text)        // to the skier
{
    if (gSkier != NULL_KEY) llRegionSayTo(gSkier, 0, text);
}

float Heading(vector v)
{
    return llAtan2(v.y, v.x);
}

// Always the same for this boat, so a script reset finds its platform again
SkiInit()
{
    gSkiChannel = -1000 - (integer)("0x" + llGetSubString((string)llGetKey(), 0, 6));
    gPlatform = NULL_KEY;
    gRider = NULL_KEY;
    gSkier = NULL_KEY;
    gSki = FALSE;
    gSkiGear = -1;
    llListen(gSkiChannel, "", NULL_KEY, "");
    SkiSay("BOAT|" + (string)llGetKey() + "|" + NULL_KEY);
}

// Someone clicked the boat
SkiTouch(key avatar)
{
    if (gPlatform != NULL_KEY && llGetListLength(llGetObjectDetails(gPlatform, [OBJECT_POS])) > 0)
    {
        if (gSkier != NULL_KEY)
        {
            llRegionSayTo(avatar, 0, "Someone is skiing.");
            return;
        }
        SkiSay("DIE");
        gPlatform = NULL_KEY;
        return;
    }
    if (llGetUnixTime() < gRezWait) return;     // one is on its way
    if (llGetInventoryType(SKI_PLATFORM) != INVENTORY_OBJECT)
    {
        llRegionSayTo(avatar, 0, "There is no \"" + SKI_PLATFORM + "\" in the boat.");
        return;
    }
    gRezWait = llGetUnixTime() + 5;
    gSkier = NULL_KEY;
    gRider = avatar;
    if (gRun && avatar == gAgent) gRider = NULL_KEY;    // do not pull the driver out of the seat

    float yaw = Heading(llRot2Fwd(llGetRot()));
    vector spot = llGetPos() - <llCos(yaw), llSin(yaw), 0> * REZ_BACK;
    spot.z = llWater(ZERO_VECTOR) + 0.1;
    llRezAtRoot(SKI_PLATFORM, spot, ZERO_VECTOR, llAxisAngle2Rot(<0,0,1>, yaw), gSkiChannel);
}

// The skier takes over a parked boat
SkiStart()
{
    if (gSki) return;
    gSki = TRUE;
    gSkiPower = 0;
    gSkiIdle = 0;
    gSkiEdge = FALSE;
    gHeading = Heading(llRot2Fwd(llGetRot()));
    gRegion = osGetRegionSize();
    llSetStatus(STATUS_PHYSICS, TRUE);
    llSetStatus(STATUS_ROTATE_Y, TRUE);
    llSetStatus(STATUS_ROTATE_Z, TRUE);
    set_engine();
    llLoopSound("Engine", 1.0);
    llSetTimerEvent(SKI_TICK);
}

// Stopped: back to a parked boat
SkiPark()
{
    gSki = FALSE;
    gSkiGear = -1;
    llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, ZERO_VECTOR);
    llSetVehicleVectorParam(VEHICLE_ANGULAR_MOTOR_DIRECTION, ZERO_VECTOR);
    llStopSound();
    SavePlace();
    llSetTimerEvent(CHECK_TIME);
}

// A button on the skier's menu
SkiCommand(string button)
{
    if (gRun)
    {
        SkiTell("The driver has the wheel.");
        return;
    }
    if (button == "Stop")
    {
        gSkiGear = -1;
        return;
    }
    if (button == "Slower")
    {
        if (gSkiGear >= 0) --gSkiGear;
        SkiTell("Speed = " + (string)(gSkiGear + 1));
        return;
    }
    SkiStart();
    gSkiIdle = 0;
    if (button == "Left") gHeading += SKI_TURN * DEG_TO_RAD;
    else if (button == "Right") gHeading -= SKI_TURN * DEG_TO_RAD;
    else if (button == "Faster")
    {
        if (gSkiGear < numGears - 1) ++gSkiGear;
        SkiTell("Speed = " + (string)(gSkiGear + 1));
    }
}

// Nobody holds a key down for the skier, so keep the motors going from here
SkiTick()
{
    vector pos = llGetPos();
    vector vel = llGetVel();
    vector fwd = llRot2Fwd(llGetRot());
    vel.z = 0;
    fwd.z = 0;

    if (gSkiGear >= 0)
    {
        // Where will we be in 3 seconds?
        vector ahead = pos + vel * 3.0 + fwd * 10.0;
        if (ahead.x < SKI_EDGE || ahead.y < SKI_EDGE || ahead.x > gRegion.x - SKI_EDGE || ahead.y > gRegion.y - SKI_EDGE)
        {
            if (!gSkiEdge) SkiTell("Region edge ahead, turning back.");
            gSkiEdge = TRUE;
            gHeading = Heading(gRegion / 2 - pos);
        }
        else
        {
            gSkiEdge = FALSE;
            if (llGround(<ahead.x - pos.x, ahead.y - pos.y, 0>) > llWater(ZERO_VECTOR) - 0.5)
            {
                gSkiGear = -1;
                SkiTell("Land ahead, stopping. Turn away, then click Faster.");
            }
        }
    }

    // Ease to the new power
    float want = 0;
    if (gSkiGear >= 0) want = llList2Float(gGearPowerList, gSkiGear);
    float change = want - gSkiPower;
    if (change > SKI_EASE) change = SKI_EASE;
    if (change < -SKI_EASE) change = -SKI_EASE;
    gSkiPower += change;

    float turn = gHeading - Heading(fwd);
    while (turn > PI) turn -= TWO_PI;
    while (turn < -PI) turn += TWO_PI;
    float spin = turn;
    if (spin > 1.0) spin = 1.0;
    if (spin < -1.0) spin = -1.0;

    if (!gNoMotor)
    {
        llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, <gSkiPower, 0, 0>);
        llSetVehicleVectorParam(VEHICLE_ANGULAR_MOTOR_DIRECTION, <0, 0, spin>);
    }

    if (gSkiGear >= 0)
    {
        gSkiIdle = 0;
        llMessageLinked(LINK_SET, (integer)llVecMag(vel), "ForwardSpin", NULL_KEY);
    }
    else
    {
        if (gSkiIdle == 0) llMessageLinked(LINK_SET, 0, "NoSpin", NULL_KEY);
        ++gSkiIdle;
        if (gSkiPower == 0.0 && llVecMag(vel) < 0.3 && llFabs(turn) < 0.05) SkiPark();
        else if (gSkiIdle > 60) SkiPark();      // 15 seconds is long enough
    }
}

// Messages from the platform
SkiListen(key id, string message)
{
    if (llGetOwnerKey(id) != llGetOwner()) return;
    gPlatform = id;

    list data = llParseString2List(message, ["|"], []);
    string command = llList2String(data, 0);

    if (command == "Uuid")
    {
        SkiSay("BOAT|" + (string)llGetKey() + "|" + (string)gRider);
    }
    else if (command == "SIT")
    {
        gSkier = llList2Key(data, 1);
        gRider = NULL_KEY;                      // seated, or someone else got on first
        llMessageLinked(LINK_SET, SKI_LINK, "SKIER", gSkier);
        SkiSay("MENU|" + (string)(!gRun));      // the menu is for a boat with no driver
    }
    else if (command == "STAND")
    {
        gSkier = NULL_KEY;
        llMessageLinked(LINK_SET, SKI_LINK, "SKIER", NULL_KEY);
        gSkiGear = -1;                          // if the skier was driving, stop
    }
    else if (gSkier != NULL_KEY && llListFindList(["Left", "Right", "Faster", "Slower", "Stop"], [command]) != -1)
    {
        SkiCommand(command);
    }
}
//==== E N D   S K I   P L A T F O R M ====

default {
    state_entry()
    {
        vector vTarget = llGetPos();
        vTarget.z = llGround( ZERO_VECTOR );
        float fWaterLevel = llWater( ZERO_VECTOR );
        if( vTarget.z < fWaterLevel )
        {
            vTarget.z = fWaterLevel;
            DEBUG("Ready to go!");
        }
        else
        {
            DEBUG("You must rezz me in water!");
        }
        llSetRegionPos(vTarget + <0,0,0.1>);
        init_engine();
        state Ground;
    }
}
 
state Ground{
 
    state_entry(){
        SavePlace();
        llSetTimerEvent(CHECK_TIME);
        llStopSound();
        SkiInit();
    }
    on_rez(integer param) {
        llResetScript();    // starts over and parks where it was rezzed
    }

    touch_start(integer count)
    {
        SkiTouch(llDetectedKey(0));
    }

    object_rez(key id)
    {
        if (llKey2Name(id) == SKI_PLATFORM) gPlatform = id;
    }

    listen(integer channel, string name, key id, string message)
    {
        SkiListen(id, message);
    }

    changed(integer what)
    {
        if (what & CHANGED_REGION_START)
        {
            // Parked: keep the saved startPos. Being driven when the region stopped: park here.
            if (gRun || gSki) SavePlace();
            gRun = 0;
            gSki = FALSE;
            gSkiGear = -1;
            llSetTimerEvent(CHECK_TIME);
        }
    }
    
    link_message(integer link, integer value, string text, key uuid)
    {    
        // This script hears its own messages too, and the Spin ones carry the speed,
        // so a speed of 1 or 2 would look like a sit or a stand.
        if (text == "ForwardSpin" || text == "BackwardSpin" || text == "NoSpin") return;
        if (value == 1 && uuid == NULL_KEY) return;     // our own "aboard" message, no rider in it

        if (value == 1)     // someone sat down
        {
            llSetTimerEvent(0);
            gAgent = uuid;
            if (gAgent != NULL_KEY){ // we have a driver
                gSki = FALSE;       // the driver wins
                gSkiGear = -1;
                llSetStatus(STATUS_PHYSICS, TRUE);
                llSetStatus(STATUS_ROTATE_Y,TRUE);
                llSetStatus(STATUS_ROTATE_Z,TRUE);
                set_engine();
                vector regionsize = osGetRegionSize();
//                vector regionsize = <256, 256, 256>;
                xlimit = (integer)regionsize.x - 15;
                ylimit = (integer)regionsize.y - 15;
                llRequestPermissions(gAgent, PERMISSION_TRIGGER_ANIMATION | PERMISSION_TAKE_CONTROLS | PERMISSION_CONTROL_CAMERA | PERMISSION_TRACK_CAMERA);
                gRun = 1; // set running
                if (gSkier != NULL_KEY) SkiSay("MENU|0");
            }
        }
        else if (value == 2)    // driver got off
        {
            if (gSki) return;   // no driver: a passenger moved while the skier drives
            gRun = 0; // turn off running
            init_engine();

            llStopAnimation( animation );
            llPushObject(gAgent, <3,3,21>, ZERO_VECTOR, FALSE);
            llReleaseControls();
            llClearCameraParams();
            llSetCameraParams([CAMERA_ACTIVE, 0]);
            llSetText("",<0,0,0>,1.0);
            llMessageLinked(LINK_SET, 0, "aboard", NULL_KEY);     // driver got off

            // stop the motors, or they start again when physics comes back on
            llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, ZERO_VECTOR);
            llSetVehicleVectorParam(VEHICLE_ANGULAR_MOTOR_DIRECTION, ZERO_VECTOR);
            llStopSound();
           // llSetStatus(STATUS_PHYSICS, FALSE);
           // llSleep(5);
            SavePlace();
           // llSetStatus(STATUS_PHYSICS, TRUE);
            llSetTimerEvent(CHECK_TIME);
            if (gSkier != NULL_KEY) SkiSay("MENU|1");   // the skier can drive now
        }
    } 
    timer()
    {
        if (gRun) return;   // being driven
        if (gSki)           // the skier is driving
        {
            SkiTick();
            return;
        }

        // Drift: compare x and y only, z belongs to the waves
        vector now = llGetPos();
        if (llVecDist(<now.x, now.y, 0>, <startPos.x, startPos.y, 0>) > MAX_DRIFT)
        {
            DEBUG("Drifted, going back to " + (string)startPos);
            llSetPos(<startPos.x, startPos.y, now.z>);
        }

        // Rotation: how far has it moved from the way it was parked?
        rotation rot = llGetRot();
        rotation moved = (ZERO_ROTATION / startRot) * rot;
        vector up = <0,0,1> * moved;
        float turn = 2 * llAtan2(moved.z, moved.s);
        if (turn > PI) turn -= TWO_PI;
        else if (turn < -PI) turn += TWO_PI;

        if (up.z < llCos(MAX_TIP * DEG_TO_RAD))
        {
            DEBUG("Tipped over, setting it upright");
            TurnTo(startRot);
        }
        else if (llFabs(turn) > MAX_TURN * DEG_TO_RAD)
        {
            DEBUG("Turned " + (string)(turn * RAD_TO_DEG) + " degrees, turning back");
            TurnTo(rot * llAxisAngle2Rot(<0,0,1>, -turn));  // heading only, keeps the rocking
        }
    }    
    
    run_time_permissions(integer perm){
        if (perm) {
            gGear = 0;
            gearshift(); 
            llTakeControls(CONTROL_FWD | CONTROL_BACK | CONTROL_DOWN | CONTROL_UP | CONTROL_RIGHT | CONTROL_LEFT | CONTROL_ROT_RIGHT | CONTROL_ROT_LEFT, TRUE, FALSE);
            init_followCam();
            llLoopSound("Engine",1.0);
            animation = gDrivingAnim;
            llMessageLinked(LINK_SET, 1, "aboard", NULL_KEY);     // driver aboard
            llSleep(1.5);
        }
    }
 
    control(key id, integer held, integer change){
        if(gRun == 0){
            return;
        }
        integer reverse = 1;
        gTurnRatio = llList2Float(gTurnRatioList, gGear);  
        vector vel = llGetVel();
        float gSpeed = llVecMag(vel);
        vector speedvec = llGetVel() / llGetRot();
        vector AngularMotor;
        vector pos = llGetPos();
        vector newPos = pos;

        if( (held & change & CONTROL_UP) || ((gGear >= 11) && (held & CONTROL_UP)) ||
            (held & change & CONTROL_RIGHT) || ((gGear >= 11) && (held & CONTROL_RIGHT)) )
        {
            gGear=gGear+1;
            if (gGear > numGears-1) gGear = numGears-1;
            gearshift();
        }
        
        if( (held & change & CONTROL_DOWN) || ((gGear >= 11) && (held & CONTROL_DOWN)) ||
            (held & change & CONTROL_LEFT) || ((gGear >= 11) && (held & CONTROL_LEFT)) )
        {
            gGear=gGear-1;
            if (gGear < 0) gGear = 0;
            gearshift();
        }
        
        if (held & CONTROL_FWD)
        {
            DEBUG("held & CONTROL_FWD");
            reverse = 1;
            // if near region edge, slow down, and veer to the right
            if (newPos.x > xlimit || newPos.x < 0.1 || newPos.y > ylimit || newPos.y < 15.0) 
            {
                llWhisper(0, "Approaching sim edge, turn away...");
            }
            if( !gNoMotor ) llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, <gGearPower,0,0>);
            llMessageLinked(LINK_SET, (integer)gSpeed, "ForwardSpin", NULL_KEY);
            if( animation == gReverseAnim )
            {
                llStopAnimation( animation );
                animation = gDrivingAnim;
            }
        }
 
        if (held & CONTROL_BACK)
        {
            DEBUG("held & CONTROL_BACK");
            if( !gNoMotor ) llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, <gReversePower, 0, 0>);
            llSetCameraParams([CAMERA_BEHINDNESS_ANGLE,-45.0]);
            llSetCameraParams([CAMERA_DISTANCE,8.0]);
            gTurnRatio = -1.0;
            reverse = -1;
            llMessageLinked(LINK_SET, (integer)gSpeed, "BackwardSpin", NULL_KEY);
            if( animation == gDrivingAnim )
            {
                animation = gReverseAnim;
                llStartAnimation( animation );
            }
        }

        if (~held & change & CONTROL_FWD)
        {
            llMessageLinked(LINK_SET, (integer)gSpeed, "NoSpin", NULL_KEY);             
        }
        
        if (~held & change & CONTROL_BACK)
        {
            llMessageLinked(LINK_SET, (integer)gSpeed, "NoSpin", NULL_KEY);             
        }
        
//        vector AngularMotor;
//        AngularMotor.y = 0;  
        if (held & (CONTROL_ROT_RIGHT))
        {
            DEBUG("held & (CONTROL_ROT_RIGHT)");
            if( reverse == 1 )
            {
                AngularMotor.x += ( gTurnRatio * 0.3 );  //1
                AngularMotor.y -= ( gTurnRatio * 0.3 );  //0.3
            }
            AngularMotor.z -= ( gTurnRatio * 1 );
//            llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, <gGearPower,0,gGearPower>);
        }
 
        if (held & (CONTROL_ROT_LEFT))
        {
            DEBUG("held & (CONTROL_ROT_LEFT)");
            if( reverse == 1 )
            {
                AngularMotor.x -= ( gTurnRatio * 0.3 );
                AngularMotor.y -= ( gTurnRatio * 0.3 );
            }
            AngularMotor.z += ( gTurnRatio * 1);
//            llSetVehicleVectorParam(VEHICLE_LINEAR_MOTOR_DIRECTION, <gGearPower,0,gGearPower>);
         }
         if( !gNoMotor ) llSetVehicleVectorParam(VEHICLE_ANGULAR_MOTOR_DIRECTION, AngularMotor);
        DEBUG("gGear= " + (string)gGear + "\n");
        DEBUG("gGearPower= " + (string)gGearPower + "\n");
        DEBUG("AngularMotor= " + (string)AngularMotor + "\n");
    }
}
