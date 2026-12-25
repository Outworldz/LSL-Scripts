// :SHOW:1
// :CATEGORY:Building
// :NAME:DreamLink Self-Repairing Bridge
// :AUTHOR:Ferd Frederix
// :KEYWORDS:bridge plank rezzer self-repairing DreamGrid
// :CREATED:2026-12-21 00:20:45
// :EDITED:2026-12-25  09:12:09
// :ID:1153
// :NUM:2054
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Lays a bridge of planks from a Bridge_end, remembers each plank by key in linkset data, and repairs missing planks.
// Touch the Bridge_end for a menu. Each bridge is named by the description of its Bridge_end.
// :CODE:
// DreamLink self-repairing bridge. ONE script, used in TWO places:
//
//   1. In the plank that gets copied (the object inside Plank 1's contents).
//      There it names the plank and deletes it when Plank 1 says so.
//   2. In Plank 1, together with that plank object.
//      There it lays the bridge, remembers it, and repairs it.
//
// The script knows which job it has: if there is an object in the contents, it is Plank 1.
//
// Plank 1 remembers the keys of the planks it rezzes (in its linkset data, so a reset or a
// region restart keeps them). It finds and deletes the planks by key, not by name, so the
// names "Rope 2", "Rope 3" ... are only for you to read.
//
// The bridge's name is the DESCRIPTION of Plank 1. With "Rope" the planks are named "Rope 1",
// "Rope 2", "Rope 3" ... An empty description means "Plank". Give every bridge in the region
// its own description, and set it before you lay the planks. You only set it on Plank 1; the
// other planks copy it from there.
//
// Plank 1 saves its position, rotation, the number of planks and the bridge's name in a
// notecard named SETTINGS. If the name does not match the description, SETTINGS is ignored,
// so a copy of Plank 1 with a new description starts as a new bridge.
// When the region restarts and SETTINGS is good, it deletes the old planks, goes home, lays
// new planks and joins them. Nobody has to be online.
//
// Touch Plank 1 to set the number of planks (this saves SETTINGS and lays them flat).
//
// Chat commands on channel 5, from you or from your own objects (the Bridge_end menu):
//   /5 planks 12 Rope   lay 12 planks, flat, and save SETTINGS
//   /5 build Rope       join the flat planks and let them hang
//   /5 reset Rope       back to the SETTINGS notecard: fresh planks, flat, physics off
//   /5 delete Rope      delete all planks but Plank 1, then lay and build the bridge again
//   /5 break Rope       remove the joints (the planks fall)
//   /5 info Rope        how many joints, and how hard the middle one pulls
//   /5 remove Rope      delete the whole bridge, Plank 1 and its SETTINGS too
// "Rope" is the bridge's name. reset and delete without a name mean every bridge.
// The others need the name, so they never mix with the older Rope Bridge builder script.
//
// Rezzed by a Bridge_end, Plank 1 copies the description of the Bridge_end and waits for it.
//
// To move the bridge: say /5 reset, delete the SETTINGS notecard, move Plank 1, reset this script.
// Needs NVIDIA PhysX, and OSSL must allow you osMakeNotecard, osSetPrimitiveParams and osDie.

float   GAP = 2.7;              // metres between planks (128.00 -> 125.51)
string  CARD = "SETTINGS";       // position | rotation | number of planks | bridge name
integer COMMANDS = 5;
integer PLANK_CHANNEL = -7751205;   // Plank 1 tells the other planks to go away on this
// How heavy the planks are, in kg per cubic metre of their box. OpenSim's default is 1000 (water), which
// makes a big plank weigh hundreds of kg, too heavy for wind to move. Lower = lighter planks that sway more
// in wind, but also bounce more under avatars. 0 = leave the planks as they are.
// (All four numbers in the material list are the density: OpenSim and SL read them in a different order.)
float   PLANK_DENSITY = 0.0;      // 0: Fred sets the density on the plank before packing it (150 tested 2026-12-21)
integer DEBUG = FALSE;           // TRUE: each plank says what it does with its name, in owner chat

Debug(string msg)
{
    if (DEBUG) llOwnerSay("[" + llGetObjectName() + " / link " + (string)llGetLinkNumber() + "] " + msg);
}

// How the bridge hangs. Keep these the same as in the Rope Bridge builder script.
list HANG = [
    PHYSX_SLACK, 0.05,           // metres each gap may open
    PHYSX_SWING, 10.0,           // degrees each plank may bend against the next (Fred: more lets planks tip over)
    PHYSX_SWAY,  30.0            // degrees the whole bridge may swing sideways
];

integer isPlankOne;
integer commandHandle;
integer askChannel;
integer askHandle;
key     query;

vector   home;                   // from SETTINGS
rotation homeRot;
integer  total;                  // 0 = no good SETTINGS

string  goal;                    // "load", "region", "reset", "delete", "build", "break" or "info"
integer joining;                 // FALSE = deleting old planks, TRUE = joining new ones
integer tries;
integer busy;                    // TRUE while laying or joining
integer fromEnd;                 // TRUE when a Bridge_end rezzed this Plank 1
list    planks;                  // keys, in order
integer rezNext;                 // number for the next plank that appears (object_rez), 0 = not laying
list    rezzed;                  // keys of planks 2, 3, 4 ... in order, also in linkset data "planks"

string Bridge()                  // the bridge's name, from the description
{
    string d = llStringTrim(llGetObjectDesc(), STRING_TRIM);
    if (d == "") return "Plank";
    return d;
}

string PlankName(integer number)
{
    return Bridge() + " " + (string)number;
}

Ask()
{
    llListenRemove(askHandle);
    askChannel = -1 - (integer)llFrand(1000000.0);
    askHandle  = llListen(askChannel, "", llGetOwner(), "");
    llTextBox(llGetOwner(), "How many planks for bridge '" + Bridge() + "'? (1-100)", askChannel);
}

// Read SETTINGS, then do what 'why' says. The dataserver event carries on from here.
Load(string why)
{
    goal = why;
    llSetObjectName(PlankName(1));
    if (llGetInventoryType(CARD) == INVENTORY_NOTECARD)
        query = llGetNotecardLine(CARD, 0);
    else
        NoSettings();
}

NoSettings()
{
    total = 0;
    if (goal == "load")
    {
        if (!fromEnd) Ask();     // a Bridge_end does the asking itself
    }
    else if (goal != "region")
        llOwnerSay("There is no good " + CARD + " notecard. Touch me to set the number of planks.");
}

Save()
{
    if (llGetInventoryType(CARD) == INVENTORY_NOTECARD) llRemoveInventory(CARD);
    osMakeNotecard(CARD, (string)home + "|" + (string)homeRot + "|" + (string)total + "|" + Bridge());
}

SaveKeys()
{
    llLinksetDataWrite("planks", llDumpList2String(rezzed, ","));
}

LoadKeys()
{
    string s = llLinksetDataRead("planks");
    if (s == "") rezzed = [];
    else rezzed = llParseString2List(s, [","], []);
}

integer Here(key k)              // is this plank still in the region?
{
    return llGetListLength(llGetObjectDetails(k, [OBJECT_POS])) > 0;
}

KillPlanks()                     // delete planks 2 and up
{
    integer i;
    for (i = 0; i < llGetListLength(rezzed); ++i)
        osDie((key)llList2String(rezzed, i));                // only works on planks I rezzed
    rezzed = [];
    SaveKeys();
    llRegionSay(PLANK_CHANNEL, "die|" + Bridge());         // for planks from before a restart
}

LetGo()                          // Plank 1: no joints, no physics
{
    physxUnjoinAll(llGetKey());
    physxSetPhysical([llGetKey()], FALSE);
}

Begin()
{
    if (goal == "build" || goal == "break" || goal == "info")
    {
        if (total < 2) { llOwnerSay("A bridge needs at least 2 planks."); return; }
        if (goal == "build" && llGetStatus(STATUS_PHYSICS))
        {
            llOwnerSay("The planks are already physical. To start fresh, say /5 delete " + Bridge() + " (Rebuild in the menu).");
            return;
        }
        busy = TRUE;
        joining = TRUE;          // the planks are there already, go and find them
        tries = 1;
        llSetTimerEvent(0.1);
        return;
    }
    busy = TRUE;
    joining = FALSE;
    llSetObjectName(PlankName(1));
    LetGo();
    if (goal == "region")
    {
        tries = 4;               // say it several times: plank scripts may start late
        llSetTimerEvent(20.0);
    }
    else
    {
        tries = 1;
        llSetTimerEvent(0.1);
    }
}

LayPlanks()
{
    string plank = llGetInventoryName(INVENTORY_OBJECT, 0);
    vector fwd   = llRot2Fwd(homeRot);
    fwd.z = 0.0;
    fwd = llVecNorm(fwd);                                     // heading only, no tilt
    rotation level = llRotBetween(<1.0, 0.0, 0.0>, fwd);

    integer i;
    rezzed  = [];
    SaveKeys();
    rezNext = 2;                                              // object_rez keeps their keys, in order
    for (i = 2; i <= total; i++)
    {
        vector spot = home - fwd * GAP * (i - 1);             // same height as Plank 1
        llSetRegionPos(spot - fwd * 0.5);                     // stand next to the spot
        llRezAtRoot(plank, spot, ZERO_VECTOR, level, i);
    }
    llSetRegionPos(home);                                     // walk back
    llSetRot(homeRot);
    llOwnerSay("Rezzed planks 2 to " + (string)total + ".");
}

Gather()                         // collect the planks by key, Plank 1 first
{
    planks = [llGetKey()];
    integer i;
    integer n = llGetListLength(rezzed);
    if (n > total - 1) n = total - 1;
    for (i = 0; i < n; ++i)
    {
        key k = (key)llList2String(rezzed, i);
        if (!Here(k)) { Missing(); return; }
        planks += k;
    }
    if (llGetListLength(planks) < total) { Missing(); return; }
    Finish();
}

Missing()
{
    --tries;
    if (tries > 0)
    {
        llSetTimerEvent(10.0);   // maybe still rezzing, look again
        return;
    }
    if (goal == "break" || goal == "info") { Finish(); return; }   // use the ones I found
    busy = FALSE;
    llOwnerSay("I cannot find plank " + (string)(llGetListLength(planks) + 1)
        + ", so I left the bridge flat. Choose Rebuild (or say /5 delete " + Bridge() + ") for fresh planks.");
}

Finish()                         // all planks are found
{
    busy = FALSE;
    if (goal == "break") Unjoin();
    else if (goal == "info") Info();
    else Join();
}

Unjoin()
{
    integer i;
    integer gone = 0;
    for (i = 0; i < llGetListLength(planks); ++i)
        gone += physxUnjoinAll(llList2Key(planks, i));
    llOwnerSay("Removed " + (string)gone + " joints.");
}

Info()
{
    integer n = llGetListLength(planks);
    list ids = physxJoints(llList2Key(planks, n / 2));
    string msg = "Bridge '" + Bridge() + "': " + (string)n + " of " + (string)total
        + " planks found. Middle plank has " + (string)llGetListLength(ids) + " joints";
    if (llGetListLength(ids) > 0)
    {
        list info = physxJointInfo(llList2Integer(ids, 0));
        msg += "; first one pulls " + (string)llRound(llList2Float(info, 1)) + " N";
        if (llList2Integer(info, 0) == PHYSX_JOINT_WAITING)
            msg += " (waiting: no plank is physical)";
    }
    llOwnerSay(msg + ".");
}

Lighten()                        // set PLANK_DENSITY on every prim of every plank
{
    float d = PLANK_DENSITY;
    list material = [PRIM_PHYSICS_MATERIAL, DENSITY, d, d, d, d];   // only the DENSITY bit is set
    llSetLinkPrimitiveParamsFast(LINK_SET, material);
    integer i;
    for (i = 1; i < llGetListLength(planks); ++i)        // 0 is me
        osSetPrimitiveParams(llList2Key(planks, i), material + [PRIM_LINK_TARGET, LINK_ALL_CHILDREN] + material);
}

Join()
{
    integer i;
    for (i = 0; i < llGetListLength(planks); ++i)
        physxUnjoinAll(llList2Key(planks, i));               // start clean
    integer joints = physxChain(planks, PHYSX_ANCHOR_FIRST | PHYSX_ANCHOR_LAST, HANG);
    if (joints < 0)
    {
        llOwnerSay("physxChain failed, error " + (string)joints + ". I left the bridge flat.");
        return;
    }
    if (PLANK_DENSITY > 0.0) Lighten();
    physxSetPhysical(planks, TRUE);
    llOwnerSay("Bridge '" + Bridge() + "' built: " + (string)total + " planks, " + (string)joints + " joints, "
        + (string)llRound(llGetMass()) + " kg each.");
}

Count(integer number)            // set the number of planks and lay them
{
    if (number < 1 || number > 100) { llOwnerSay("Give a number from 1 to 100."); return; }
    if (busy) { llOwnerSay("I am still working. Try again in a minute."); return; }
    if (!llGetStatus(STATUS_PHYSICS))
    {
        home    = llGetPos();
        homeRot = llGetRot();
    }
    else if (total == 0)
    {
        llOwnerSay("I am physical, so this is not my proper place. Turn my physics off, put me where the bridge starts, and touch me again.");
        return;
    }
    // Physical with good SETTINGS: keep the saved place, change only the number.
    total = number;
    Save();
    goal = "reset";
    Begin();
}

Command(string msg)              // "reset", "reset rope", "planks 12 rope" ...
{
    string  word = msg;
    string  who  = "";
    integer number;
    integer space = llSubStringIndex(msg, " ");
    if (space > 0)
    {
        word = llGetSubString(msg, 0, space - 1);
        who  = llStringTrim(llGetSubString(msg, space + 1, -1), STRING_TRIM);
    }
    if (word == "planks")        // the number comes before the name
    {
        number = (integer)who;
        space  = llSubStringIndex(who, " ");
        if (space < 0) return;
        who = llStringTrim(llGetSubString(who, space + 1, -1), STRING_TRIM);
    }
    if (who == "")
    {
        if (word != "reset" && word != "delete") return;
    }
    else if (who != llToLower(Bridge())) return;

    if (llListFindList(["planks", "build", "reset", "delete", "break", "info", "remove"], [word]) < 0) return;
    if (busy) { llOwnerSay("I am still working. Try again in a minute."); return; }

    if (word == "planks") Count(number);
    else if (word == "remove")
    {
        KillPlanks();
        llOwnerSay("Bridge '" + Bridge() + "' is deleted.");
        llDie();
    }
    else Load(word);
}

Setup(integer number)
{
    llSetTimerEvent(0.0);
    busy = FALSE;
    llListenRemove(commandHandle);
    isPlankOne = (llGetInventoryNumber(INVENTORY_OBJECT) > 0);
    Debug("Setup: start number " + (string)number + ", isPlankOne " + (string)isPlankOne
        + ", objects inside: " + (string)llGetInventoryNumber(INVENTORY_OBJECT));
    if (number > 0)
    {
        // Copy the bridge's name from what rezzed me: a Bridge_end, or Plank 1.
        list d = llGetObjectDetails(osGetRezzingObject(), [OBJECT_DESC]);
        if (llGetListLength(d) > 0) llSetObjectDesc(llList2String(d, 0));
    }
    if (isPlankOne)
    {
        fromEnd = (number == 1);
        LoadKeys();
        commandHandle = llListen(COMMANDS, "", NULL_KEY, "");
        Load("load");
    }
    else
    {
        Debug("plank: start number " + (string)number + ", description '" + llGetObjectDesc() + "'");
        if (number > 1) llSetObjectName(PlankName(number));
        Debug("plank: name is now '" + llGetObjectName() + "', root name '" + llList2String(llGetLinkPrimitiveParams(LINK_ROOT, [PRIM_NAME]), 0) + "'");
        commandHandle = llListen(PLANK_CHANNEL, "", NULL_KEY, "die|" + Bridge());
    }
}

default
{
    state_entry()
    {
        Setup(llGetStartParameter());
    }

    on_rez(integer number)
    {
        if (number == 1 && llGetInventoryType(CARD) == INVENTORY_NOTECARD)
        {
            llRemoveInventory(CARD);   // new bridge from a Bridge_end: old place does not count
            llLinksetDataDelete("planks");
            query = NULL_KEY;
            total = 0;
        }
        Setup(number);
    }

    changed(integer what)
    {
        if (isPlankOne)
        {
            if (what & CHANGED_REGION_START)
            {
                busy = FALSE;
                llSetTimerEvent(0.0);
               // Load("region");
            }
        }
        else if ((what & CHANGED_INVENTORY) && llGetInventoryNumber(INVENTORY_OBJECT) > 0)
            llResetScript();     // somebody put the plank in: I am Plank 1 now
    }

    touch_start(integer n)
    {
        if (!isPlankOne) return;
        if (llDetectedKey(0) != llGetOwner()) return;
        Ask();
    }

    listen(integer ch, string name, key id, string msg)
    {
        if (ch == PLANK_CHANNEL)
        {
            if (!isPlankOne && llGetOwnerKey(id) == llGetOwner()) llDie();
            return;
        }

        if (ch == COMMANDS)
        {
            if (llGetOwnerKey(id) == llGetOwner())
                Command(llToLower(llStringTrim(msg, STRING_TRIM)));
            return;
        }

        // The answer to "How many planks?"
        llListenRemove(askHandle);
        Count((integer)msg);
    }

    // Plank 1 keeps the key of each new plank, in the order it rezzed them. That is how it finds
    // them later. It also tries to name them; the names are only for people to read.
    object_rez(key child)
    {
        Debug("object_rez " + (string)child + ", isPlankOne " + (string)isPlankOne + ", rezNext " + (string)rezNext);
        if (!isPlankOne || rezNext < 2) return;
        rezzed += child;
        osSetPrimitiveParams(child, [PRIM_NAME, PlankName(rezNext), PRIM_DESC, Bridge()]);
        Debug("named it '" + llKey2Name(child) + "'");
        if (++rezNext > total)
        {
            rezNext = 0;
            SaveKeys();
        }
    }

    dataserver(key id, string data)
    {
        if (id != query) return;
        list d = llParseString2List(data, ["|"], []);
        integer number = (integer)llList2String(d, 2);
        vector  place  = (vector)llList2String(d, 0);
        string  saved  = llList2String(d, 3);
        if (saved == "") saved = "Plank";     // notecard from before bridges had names
        if (saved != Bridge() || number < 1 || number > 100 || place == ZERO_VECTOR)
        {
            NoSettings();
            return;
        }
        home    = place;
        homeRot = (rotation)llList2String(d, 1);
        total   = number;
        if (goal == "load")
            llOwnerSay("I have my " + CARD + ". Say /5 reset or /5 delete to restore the bridge, or touch me to change the number of planks.");
        else
            Begin();
    }

    timer()
    {
        llSetTimerEvent(0.0);
        if (joining)
        {
            Gather();
            return;
        }
        if (tries > 0)
        {
            --tries;
            KillPlanks();
            llSetTimerEvent(10.0);
            return;
        }
        LetGo();
        LayPlanks();
        if (goal == "reset")
        {
            busy = FALSE;
            llOwnerSay("Bridge '" + Bridge() + "' is flat, physics off. Say /5 build " + Bridge() + ", or pick Build in the Bridge_end menu.");
            return;
        }
        if (total < 2) { busy = FALSE; return; }   // nothing to join
        joining = TRUE;
        tries = 4;
        llSetTimerEvent(10.0);   // give the new planks time to appear
    }
}
