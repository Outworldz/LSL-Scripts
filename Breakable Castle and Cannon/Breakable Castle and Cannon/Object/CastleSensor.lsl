// :SHOW:1
// :CATEGORY:Games
// :NAME:Breakable Castle and Cannon
// :AUTHOR:Ferd Frederix
// :KEYWORDS:castle cannon physics PhysX breakable DreamGrid
// :CREATED:2026-12-24 00:22:03
// :EDITED:2026-12-25  09:12:08
// :ID:1150
// :NUM:2146
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// A breakable castle tower of 125 linked stone blocks and a cannon that shoots it down.
// CastleBuilder builds the tower; hard hits knock blocks loose. Cannon has Up/Down/Left/Right/Fire!/Build menu.
// CastleRezzer rebuilds a finished castle in seconds. Needs a physics engine such as PhysX. See Castle_HowTo.
// :CODE:
// CastleSensor - shows link 3 while a castle has blocks left, link 2 when all are shot off.
// Counts the blocks still linked to each castle. The base (root prim) and loose blocks don't count.
// Goes in the root prim of a linked object with at least 3 prims.

string NAME  = "Castle";    // exact object name to look for, capitals matter
float  RANGE = 20.0;        // meters, measured to the center of each castle base
float  EVERY = 5.0;         // seconds between looks

integer gCount = -1;        // blocks left at the last look, -1 = not looked yet

Start()
{
    gCount = -1;
    llSensorRepeat(NAME, NULL_KEY, ACTIVE | PASSIVE | SCRIPTED, RANGE, PI, EVERY);
}

Show(integer count)
{
    if (count == gCount) return;    // nothing changed
    gCount = count;

    float none = (float)(count == 0);           // 1.0 = no blocks left
    llSetLinkAlpha(2, none, ALL_SIDES);
    llSetLinkAlpha(3, 1.0 - none, ALL_SIDES);
}

default
{
    state_entry()
    {
        Start();
    }

    on_rez(integer param)
    {
        llResetScript();
    }

    changed(integer what)
    {
        if (what & CHANGED_REGION_START) Start();
    }

    sensor(integer count)
    {
        // OpenSim reports the 16 nearest castles at most
        integer blocks = 0;
        integer i;
        for (i = 0; i < count; ++i)
        {
            integer prims = llGetObjectPrimCount(llDetectedKey(i));
            if (prims > 1) blocks += prims - 1;     // less the base
        }
        Show(blocks);
    }

    no_sensor()
    {
        Show(0);
    }
}
