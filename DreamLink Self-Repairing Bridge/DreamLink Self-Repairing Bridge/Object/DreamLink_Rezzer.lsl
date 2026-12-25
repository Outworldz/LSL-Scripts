// :SHOW:1
// :CATEGORY:Building
// :NAME:DreamLink Self-Repairing Bridge
// :AUTHOR:Ferd Frederix
// :KEYWORDS:bridge plank rezzer self-repairing DreamGrid
// :CREATED:2026-12-20 18:09:35
// :EDITED:2026-12-22  20:03:43
// :ID:1153
// :NUM:2055
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Lays a bridge of planks from a Bridge_end, remembers each plank by key in linkset data, and repairs missing planks.
// Touch the Bridge_end for a menu. Each bridge is named by the description of its Bridge_end.
// :CODE:
// Bridge_end menu: goes in the Bridge_end, together with ONE object: Plank 1.
// (Plank 1 holds "DreamLink bridge.lsl" and the plank that gets copied.)
//
// Rez the Bridge_end and it rezzes Plank 1 one plank length away, along its own -X.
// Touch it (owner only) for the menu. It passes your choice to Plank 1 on channel 5.
//
// The bridge's name is the DESCRIPTION of the Bridge_end. If that is empty, it takes the name
// of the object in its contents, without the " 1", and writes it in the description. So it
// still knows its bridge after a reset or a region restart. Give every Bridge_end in the
// region its own description before you lay planks.
//
// To move a bridge: Delete, move the Bridge_end, then Planks and Build.

// Where Plank 1 goes, from the centre of the Bridge_end, in metres:
//   x = along the bridge (minus = the way the planks go), y = to the side, z = up.
// Only the heading of the Bridge_end counts, not its tilt, so Plank 1 always comes out level.
vector  OFFSET = <-2.49, 0.0, 0.0>;
integer COMMANDS = 5;            // Plank 1 listens here

integer menuChannel;
integer menuHandle;
integer asking;                  // TRUE while the text box is open
string  pending;                 // what to tell Plank 1 once it is found; "rez" = nothing
integer waiting;                 // TRUE while a new Plank 1 is on its way
integer tries;

string Bridge()
{
    string d = llStringTrim(llGetObjectDesc(), STRING_TRIM);
    if (d != "" && d != "(No Description)") return d;
    d = llStringTrim(llGetInventoryName(INVENTORY_OBJECT, 0), STRING_TRIM);
    if (llStringLength(d) > 2 && llGetSubString(d, -2, -1) == " 1") d = llGetSubString(d, 0, -3);
    if (d == "") d = "Plank";
    llSetObjectDesc(d);          // remember it
    return d;
}

OpenListen()
{
    llListenRemove(menuHandle);
    menuChannel = -1 - (integer)llFrand(1000000.0);
    menuHandle  = llListen(menuChannel, "", llGetOwner(), "");
}

Menu()
{
    OpenListen();
    asking = FALSE;
    llDialog(llGetOwner(), "Bridge '" + Bridge() + "'\n"
        + "Planks: how many, and lay them flat\n"
        + "Build: join them and let them hang\n"
        + "Flat: fresh planks, flat, no physics\n"
        + "Rebuild: fresh planks, and build\n"
        + "Break: remove the joints, planks fall\n"
        + "Info: joints and pull\n"
        + "Delete: remove the whole bridge",
        ["Break", "Info", "Delete", "Flat", "Rebuild", "Cancel", "Planks", "Build"], menuChannel);
}

// Find Plank 1 first, then tell it.
Tell(string what)
{
    pending = what;
    if (waiting) return;         // it is on its way, the timer looks for it
    Look();
}

Look()
{
    llSensor(Bridge() + " 1", NULL_KEY, ACTIVE | PASSIVE, 96.0, PI);
}

RezPlankOne()
{
    string part = llGetInventoryName(INVENTORY_OBJECT, 0);
    if (part == "")
    {
        llOwnerSay("Put Plank 1 in my contents first.");
        return;
    }
    vector fwd = llRot2Fwd(llGetRot());
    rotation level = llEuler2Rot(<0.0, 0.0, llAtan2(fwd.y, fwd.x)>);   // heading only, no tilt or roll
    waiting = TRUE;
    tries   = 5;
    llRezAtRoot(part, llGetPos() + OFFSET * level, ZERO_VECTOR, level, 1);   // 1 = "a Bridge_end rezzed you"
    llSetTimerEvent(3.0);
}

NotFound()
{
    if (waiting)
    {
        --tries;
        if (tries > 0) { llSetTimerEvent(3.0); return; }
        waiting = FALSE;
        llOwnerSay("Plank 1 did not answer. Can you rez here, and does it have the DreamLink bridge script and a plank in it?");
        return;
    }
    if (pending == "rez" || llSubStringIndex(pending, "planks ") == 0) RezPlankOne();
    else llOwnerSay("There is no bridge '" + Bridge() + "' here yet. Touch me and choose Planks.");
}

default
{
    state_entry()
    {
        Bridge();                // fills in the description if it is empty
    }

    on_rez(integer param)
    {
        llSetTimerEvent(0.0);
        waiting = FALSE;
        Tell("rez");
    }

    touch_start(integer n)
    {
        if (llDetectedKey(0) == llGetOwner()) Menu();
    }

    listen(integer ch, string name, key id, string msg)
    {
        llListenRemove(menuHandle);
        if (asking)
        {
            asking = FALSE;
            integer number = (integer)msg;
            if (number < 1 || number > 100) llOwnerSay("Give a number from 1 to 100.");
            else Tell("planks " + (string)number);
        }
        else if (msg == "Planks")
        {
            OpenListen();
            asking = TRUE;
            llTextBox(llGetOwner(), "How many planks for bridge '" + Bridge() + "'? (1-100)", menuChannel);
        }
        else if (msg == "Build")   Tell("build");
        else if (msg == "Flat")    Tell("reset");
        else if (msg == "Rebuild") Tell("delete");
        else if (msg == "Break")   Tell("break");
        else if (msg == "Info")    Tell("info");
        else if (msg == "Delete")  Tell("remove");
    }

    timer()
    {
        llSetTimerEvent(0.0);
        Look();
    }

    sensor(integer count)
    {
        integer i;
        integer found = FALSE;
        for (i = 0; i < count; ++i)
            if (llDetectedName(i) == Bridge() + " 1" && llDetectedOwner(i) == llGetOwner()) found = TRUE;
        if (!found) { NotFound(); return; }

        if (pending != "rez")
            llRegionSay(COMMANDS, pending + " " + Bridge());
        else if (waiting)
            llOwnerSay("Bridge '" + Bridge() + "' is ready. Touch me and choose Planks.");
        else
            llOwnerSay("There already is a bridge '" + Bridge() + "' here, so I did not rez another. For a new bridge, change my description, then touch me and choose Planks.");
        waiting = FALSE;
    }

    no_sensor()
    {
        NotFound();
    }
}
