// :SHOW:1
// :CATEGORY:Boat
// :NAME:Ski Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat ski water ski tow rope HUD vehicle physics PhysX DreamGrid
// :CREATED:2026-12-24 19:20:09
// :EDITED:2026-12-25  09:12:17
// :ID:1187
// :NUM:2154
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat that tows a water skier. With no driver aboard, the skier drives the boat from a HUD.
// In the boat: boat (root prim), drivers seat (seat prim), ski rope from boat (stern prim), and the Ski Platform object in its Contents.
// In the Ski Platform: skiplatform, ski menu, one ski animation, the tow handle and the HUD.
// In the tow handle: handle. In the HUD root prim: ski hud. The boat also needs a sound named Engine and an animation named sDrive.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
// Breakwater Blue Ski Boat - Skier's HUD
// Goes in the root prim of the HUD. The buttons are prims named
// Left, Right, Faster, Slower and Stop. If a prim needs another name
// (the root prim's name is the HUD's own name), put the word in its Description.
// The HUD goes in the ski platform, which attaches it to the skier.

integer HUD_CHANNEL = -827463;      // same as in "ski menu.txt"
list    BUTTONS     = ["Left", "Right", "Faster", "Slower", "Stop"];
float   CHECK       = 5.0;          // seconds between checks
integer OFF_AFTER   = 6;            // checks without a seat before it takes itself off

integer gOff;                       // checks in a row the wearer was not seated

// What the wearer sits on: the ski platform. NULL_KEY = not seated.
key Seat()
{
    key wearer = llGetOwner();
    list d = llGetObjectDetails(wearer, [OBJECT_ROOT]);
    if (llGetListLength(d) == 0) return NULL_KEY;
    key root = llList2Key(d, 0);
    if (root == wearer) return NULL_KEY;
    return root;
}

Send(string text)
{
    key seat = Seat();
    if (seat != NULL_KEY) llRegionSayTo(seat, HUD_CHANNEL, text);
}

// The button word in a name or description, or "" if there is none
string Button(string text)
{
    text = llToLower(llStringTrim(text, STRING_TRIM));
    integer i;
    for (i = 0; i < 5; ++i)
    {
        string word = llList2String(BUTTONS, i);
        if (llToLower(word) == text) return word;
    }
    return "";
}

Start()
{
    gOff = 0;
    llSetTimerEvent(0);
    if (llGetAttached() == 0) return;   // on the ground, being edited
    llSetTimerEvent(CHECK);
    Send("HUD");                        // tell the platform we are here
}

default
{
    state_entry()
    {
        llListen(HUD_CHANNEL, "", NULL_KEY, "HUD?");
        Start();
    }

    attach(key avatar)
    {
        if (avatar != NULL_KEY) Start();
    }

    listen(integer channel, string name, key id, string message)
    {
        llRegionSayTo(id, HUD_CHANNEL, "HUD");
    }

    touch_start(integer count)
    {
        integer link = llDetectedLinkNumber(0);
        list d = llGetLinkPrimitiveParams(link, [PRIM_NAME, PRIM_DESC]);
        string button = Button(llList2String(d, 0));
        if (button == "") button = Button(llList2String(d, 1));
        if (button != "") Send(button);
    }

    timer()
    {
        if (Seat() != NULL_KEY)
        {
            gOff = 0;
            return;
        }
        ++gOff;
        if (gOff >= OFF_AFTER)
        {
            gOff = 0;
            llRequestPermissions(llGetOwner(), PERMISSION_ATTACH);  // no question asked, we are worn
        }
    }

    run_time_permissions(integer perm)
    {
        if (perm & PERMISSION_ATTACH) llDetachFromAvatar();
    }
}
