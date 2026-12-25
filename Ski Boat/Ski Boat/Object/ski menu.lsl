// :SHOW:1
// :CATEGORY:Boat
// :NAME:Ski Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat ski water ski tow rope HUD vehicle physics PhysX DreamGrid
// :CREATED:2026-12-24 19:20:23
// :EDITED:2026-12-25  09:12:17
// :ID:1187
// :NUM:2155
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat that tows a water skier. With no driver aboard, the skier drives the boat from a HUD.
// In the boat: boat (root prim), drivers seat (seat prim), ski rope from boat (stern prim), and the Ski Platform object in its Contents.
// In the Ski Platform: skiplatform, ski menu, one ski animation, the tow handle and the HUD.
// In the tow handle: handle. In the HUD root prim: ski hud. The boat also needs a sound named Engine and an animation named sDrive.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
// Breakwater Blue Ski Boat - Skier's HUD, Handle and Menu
// Goes in the ski platform, next to "skiplatform.txt".
// Puts the ski handle and the HUD on the skier, and passes the HUD's buttons on.
// The old pop-up menu is only used if the HUD cannot be worn.
// It is a script of its own because llDialog stops a script for a second,
// and the platform must not stop steering.

integer TOW_CHANNEL = -827462;      // the handle announces itself here
integer HUD_CHANNEL = -827463;      // same as in "ski hud.txt"

integer LINK_SKIER   = 101;         // from the platform: key = skier, NULL_KEY = nobody
integer LINK_MENU    = 102;         // from the platform: "1" = show it, "0" = there is a driver
integer LINK_COMMAND = 103;         // to the platform: the button that was clicked

integer ADD = 128;                  // add to what is worn there, do not replace it

list BUTTONS = ["Slower", "Stop", "Faster", "Left", " ", "Right"];

key     gSkier;
integer gMenuOn;
integer gMenuChannel;
integer gMenuListen;
integer gTowListen;
integer gHudListen;
integer gHandle = -1;               // seconds since we began looking, -1 = done
integer gHud    = -1;               // the same for the HUD
integer gHudWorn;

ShowMenu()
{
    if (gSkier != NULL_KEY && gMenuOn)
        llDialog(gSkier, "You are driving the boat.\nClick the ski platform to get this menu back.", BUTTONS, gMenuChannel);
}

integer IsButton(string text)
{
    return (text != " " && llListFindList(BUTTONS, [text]) != -1);
}

// The object with this word in its name
string FindObject(string word)
{
    integer i;
    integer count = llGetInventoryNumber(INVENTORY_OBJECT);
    for (i = 0; i < count; ++i)
    {
        string name = llGetInventoryName(INVENTORY_OBJECT, i);
        if (llSubStringIndex(llToLower(name), word) != -1) return name;
    }
    return "";
}

// The timer runs only while something still has to be put on
SetTimer()
{
    if (gHandle >= 0 || gHud >= 0) llSetTimerEvent(1.0);
    else llSetTimerEvent(0);
}

HandleFound()
{
    gHandle = -1;
    if (gTowListen) llListenRemove(gTowListen);
    gTowListen = 0;
    SetTimer();
}

Clear()
{
    HandleFound();
    gHud = -1;
    gHudWorn = FALSE;
    SetTimer();
    if (gMenuListen) llListenRemove(gMenuListen);
    if (gHudListen) llListenRemove(gHudListen);
    gMenuListen = 0;
    gHudListen = 0;
    gMenuOn = FALSE;
    gSkier = NULL_KEY;
}

default
{
    state_entry()
    {
        Clear();
    }

    link_message(integer link, integer number, string text, key id)
    {
        if (number == LINK_SKIER)
        {
            Clear();
            if (id == NULL_KEY) return;

            gSkier = id;
            gMenuChannel = -1000000 - (integer)llFrand(1000000000.0);
            gMenuListen = llListen(gMenuChannel, "", gSkier, "");
            gHudListen = llListen(HUD_CHANNEL, "", NULL_KEY, "");

            // A worn handle announces itself every second. Hear one: nothing to do.
            gTowListen = llListen(TOW_CHANNEL, "", NULL_KEY, "");
            gHandle = 0;
            SetTimer();
        }
        else if (number == LINK_MENU)
        {
            integer on = (integer)text;
            if (on == gMenuOn) return;
            gMenuOn = on;
            if (gMenuOn && !gHudWorn)
            {
                llRegionSayTo(gSkier, HUD_CHANNEL, "HUD?");     // is one worn already?
                gHud = 0;
                SetTimer();
            }
            else if (!gMenuOn)
            {
                gHud = -1;
                SetTimer();
            }
        }
    }

    listen(integer channel, string name, key id, string message)
    {
        if (channel == gMenuChannel)            // the pop-up menu
        {
            if (IsButton(message)) llMessageLinked(LINK_THIS, LINK_COMMAND, message, gSkier);
            if (!gHudWorn) ShowMenu();
            return;
        }

        if (llGetOwnerKey(id) != gSkier) return;    // someone else's handle or HUD

        if (channel == TOW_CHANNEL)
        {
            if (llSubStringIndex(message, "HANDLE|") == 0) HandleFound();
        }
        else if (channel == HUD_CHANNEL)
        {
            gHudWorn = TRUE;
            gHud = -1;
            SetTimer();
            if (IsButton(message)) llMessageLinked(LINK_THIS, LINK_COMMAND, message, gSkier);
        }
    }

    touch_start(integer count)
    {
        if (llDetectedKey(0) == gSkier) ShowMenu();     // a spare, if the HUD was taken off
    }

    timer()
    {
        // The osForce calls come last in the event: if one is refused, the event ends there.
        // The clocks are already counted up, so the next step still comes.
        if (gHandle >= 0) ++gHandle;
        if (gHud >= 0) ++gHud;

        if (gHud == 2)
        {
            if (gHandle == 4) gHandle = 3;      // one at a time, the handle goes next
            string hud = FindObject("hud");
            if (hud == "")
            {
                gHud = -1;
                SetTimer();
                llOwnerSay("Put the HUD in the ski platform. Its name must have \"HUD\" in it.");
                ShowMenu();
                return;
            }
            osForceAttachToOtherAvatarFromInventory(gSkier, hud, ATTACH_HUD_BOTTOM | ADD);
        }
        else if (gHandle == 4)
        {
            string handle = FindObject("handle");
            if (handle == "")
            {
                HandleFound();
                llOwnerSay("Put the ski handle in the ski platform. Its name must have \"handle\" in it.");
                return;
            }
            osForceAttachToOtherAvatarFromInventory(gSkier, handle, ATTACH_RHAND | ADD);
        }
        else if (gHud == 10)            // not allowed here, or it did not work
        {
            gHud = -1;
            SetTimer();
            ShowMenu();
        }
        else if (gHandle >= 12)         // the same for the handle: hand it over instead
        {
            HandleFound();
            llRegionSayTo(gSkier, 0, "Please wear the ski handle you just received.");
            llGiveInventory(gSkier, FindObject("handle"));
        }
    }
}
