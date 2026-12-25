// :SHOW:1
// :CATEGORY:Environment
// :NAME:Region Environment Setter
// :AUTHOR:Ferd Frederix
// :KEYWORDS:EEP environment windlight sky day cycle region estate DreamGrid
// :CREATED:2026-12-24 15:03:15
// :EDITED:2026-12-25  09:12:15
// :ID:1186
// :NUM:2150
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Saves an EEP day cycle as the shared environment of one region, or of many regions as you teleport through them.
// Put it in a prim with one or more day cycle settings items. An optional Regions notecard lists the regions to change.
// The owner must be estate owner or manager. This replaces the region's environment.
// :CODE:
// Region Environment Setter
// Saves an EEP day cycle as the shared environment of a region, one region or many.
//
// SETUP
//   1. Put this script in a prim, with one or more DAY CYCLE settings items.
//      (Single skies and water items do not work: OpenSim only accepts day cycles here.)
//   2. Optional: add a notecard named "Regions", one region per line:
//          Welcome
//          Sandbox = My Sunset Day
//      A line without "=" uses the day cycle picked in the menu.
//      With this notecard, Tour changes ONLY the regions listed.
//
// USE
//   One region:   rez or wear the prim, touch it, Pick, then Apply here.
//   Many regions: WEAR it, touch it, Pick, Tour ON, then teleport to each region.
//                 Each region is set once, a few seconds after you arrive.
//
// The owner must be estate owner or manager in each region.
// This REPLACES the region's environment. A script cannot save the old one, so
// save an OAR first if you may want it back. "Reset" gives the OpenSim default.

string  NOTECARD   = "Regions";
integer TRANSITION = 5;       // seconds to fade to the new environment
float   SETTLE     = 8.0;     // seconds to wait after arriving in a region
float   MENU_TIME  = 120.0;   // seconds before an unused menu closes
float   DAY_HOURS  = 0.0;     // length of a day, 4 to 168; 0 = leave as it is
float   DAY_OFFSET = 100.0;   // hours, -11.5 to 11.5; 100 = leave as it is
integer PER_PAGE   = 9;

string  gCycle;               // day cycle picked in the menu
integer gTour;                // TRUE while Tour is on
list    gDone;                // regions set during this tour
integer gHasCard;             // TRUE if the Regions notecard exists
integer gCardReady;           // TRUE when it has been read
list    gRegions;             // strided: lower case region name, day cycle or ""
key     gQuery;
integer gLine;
integer gChannel;
integer gListen;
integer gPage;
integer gArriving;            // TRUE while the timer is waiting for a region to settle

say(string text)
{
    llOwnerSay(text);
}

closeMenu()
{
    if (gListen) llListenRemove(gListen);
    gListen = 0;
}

ask(string text, list buttons)
{
    closeMenu();
    gChannel = -1000000 - (integer)llFrand(1000000000.0);
    gListen = llListen(gChannel, "", llGetOwner(), "");
    if (!gArriving) llSetTimerEvent(MENU_TIME);
    llDialog(llGetOwner(), text, buttons, gChannel);
}

mainMenu()
{
    string picked = gCycle;
    if (picked == "") picked = "(none)";
    string tour = "OFF";
    string tourButton = "Tour ON";
    if (gTour)
    {
        tour = "ON";
        tourButton = "Tour OFF";
    }
    ask("\nRegion: " + llGetRegionName()
        + "\nDay cycle: " + llGetSubString(picked, 0, 60)
        + "\nTour: " + tour
        + "\n\nApply replaces this region's environment for everyone.",
        ["Reset", tourButton, "Close", "Pick", "Apply here"]);
}

pickMenu()
{
    integer total = llGetInventoryNumber(INVENTORY_SETTING);
    if (total == 0)
    {
        say("Put a day cycle settings item in this prim first.");
        return;
    }
    integer pages = (total + PER_PAGE - 1) / PER_PAGE;
    if (gPage >= pages) gPage = 0;
    if (gPage < 0) gPage = pages - 1;

    string text = "\nPick a day cycle:";
    list buttons = ["<<", "Back", ">>"];
    integer i = gPage * PER_PAGE;
    integer end = i + PER_PAGE;
    if (end > total) end = total;
    for (; i < end; ++i)
    {
        text += "\n" + (string)(i + 1) + ". "
            + llGetSubString(llGetInventoryName(INVENTORY_SETTING, i), 0, 35);
        buttons += [(string)(i + 1)];
    }
    ask(text, buttons);
}

// Save the day cycle on the region this prim is in now. TRUE if it worked.
integer apply(string cycle)
{
    string region = llGetRegionName();
    if (cycle == "")
    {
        say(region + ": no day cycle picked. Touch me and choose Pick.");
        return FALSE;
    }
    if (llGetInventoryType(cycle) != INVENTORY_SETTING)
    {
        say(region + ": there is no settings item named '" + cycle + "' in this prim.");
        return FALSE;
    }

    integer result = osReplaceRegionEnvironment(TRANSITION, cycle,
        DAY_HOURS, DAY_OFFSET, 0.0, 0.0, 0.0);

    if (result > 0)
    {
        say(region + ": set to '" + cycle + "'.");
        return TRUE;
    }
    if (result == -3)
        say(region + ": NOT changed. You are not estate owner or manager here.");
    else if (result == -4)
        say(region + ": NOT changed. Could not load '" + cycle + "'.");
    else if (result == -5)
        say(region + ": NOT changed. '" + cycle + "' is not a day cycle.");
    else
        say(region + ": NOT changed. Error " + (string)result + ".");
    return FALSE;
}

// Called on a tour once the region has settled.
tourStop()
{
    string region = llGetRegionName();
    string name = llToLower(region);
    if (llListFindList(gDone, [name]) != -1) return;

    string cycle = gCycle;
    if (gHasCard)
    {
        if (!gCardReady)
        {
            say(region + ": skipped, the '" + NOTECARD + "' notecard is not read yet.");
            return;
        }
        integer at = findRegion(name);
        if (at == -1)
        {
            say(region + ": skipped, not in the '" + NOTECARD + "' notecard.");
            return;
        }
        string own = llList2String(gRegions, at + 1);
        if (own != "") cycle = own;
    }
    if (apply(cycle)) gDone += [name];
}

// Index of a region in gRegions, or -1. Looks at the names only.
integer findRegion(string name)
{
    integer i;
    integer n = llGetListLength(gRegions);
    for (i = 0; i < n; i += 2)
    {
        if (llList2String(gRegions, i) == name) return i;
    }
    return -1;
}

// Wait for the region to settle, then tourStop() runs from the timer.
arrive()
{
    closeMenu();
    gArriving = TRUE;
    llSetTimerEvent(SETTLE);
}

load()
{
    if (llGetInventoryType(gCycle) != INVENTORY_SETTING) gCycle = "";
    if (gCycle == "" && llGetInventoryNumber(INVENTORY_SETTING) == 1)
        gCycle = llGetInventoryName(INVENTORY_SETTING, 0);

    gRegions = [];
    gLine = 0;
    gCardReady = FALSE;
    gHasCard = (llGetInventoryType(NOTECARD) == INVENTORY_NOTECARD);
    if (gHasCard) gQuery = llGetNotecardLine(NOTECARD, gLine);
}

default
{
    state_entry()
    {
        load();
        say("Ready. Touch me for the menu.");
    }

    touch_start(integer n)
    {
        if (llDetectedKey(0) == llGetOwner()) mainMenu();
    }

    listen(integer channel, string name, key id, string message)
    {
        closeMenu();
        if (!gArriving) llSetTimerEvent(0.0);

        if (message == "Apply here") apply(gCycle);
        else if (message == "Pick")
        {
            gPage = 0;
            pickMenu();
        }
        else if (message == "<<")
        {
            --gPage;
            pickMenu();
        }
        else if (message == ">>")
        {
            ++gPage;
            pickMenu();
        }
        else if (message == "Back") mainMenu();
        else if (message == "Tour ON")
        {
            if (llGetAttached() == 0)
                say("Wear me first. Tour works by teleporting with me.");
            else if (gCycle == "" && !gHasCard)
                say("Pick a day cycle first.");
            else
            {
                gTour = TRUE;
                gDone = [];
                if (gHasCard) say("Tour ON. Only regions in the '" + NOTECARD + "' notecard will change.");
                else say("Tour ON. EVERY region you enter with estate rights will change to '" + gCycle + "'.");
                arrive();
            }
        }
        else if (message == "Tour OFF")
        {
            gTour = FALSE;
            gArriving = FALSE;
            llSetTimerEvent(0.0);
            say("Tour OFF. Regions set: " + (string)llGetListLength(gDone) + ".");
        }
        else if (message == "Reset")
            ask("\nReset " + llGetRegionName() + " to the OpenSim default environment?",
                ["Yes, reset", "Back"]);
        else if (message == "Yes, reset")
        {
            integer result = osResetEnvironment(0, TRANSITION);
            if (result > 0) say(llGetRegionName() + ": reset to the default environment.");
            else say(llGetRegionName() + ": NOT reset. Error " + (string)result + ".");
        }
        else if ((integer)message > 0)
        {
            gCycle = llGetInventoryName(INVENTORY_SETTING, (integer)message - 1);
            mainMenu();
        }
    }

    dataserver(key query, string data)
    {
        if (query != gQuery) return;
        if (data == EOF)
        {
            gCardReady = TRUE;
            say("Notecard read: " + (string)(llGetListLength(gRegions) / 2) + " regions.");
            return;
        }
        data = llStringTrim(data, STRING_TRIM);
        if (data != "")
        {
            integer eq = llSubStringIndex(data, "=");
            string region = data;
            string cycle = "";
            if (eq > 0)
            {
                region = llStringTrim(llGetSubString(data, 0, eq - 1), STRING_TRIM);
                cycle = llStringTrim(llDeleteSubString(data, 0, eq), STRING_TRIM);
            }
            gRegions += [llToLower(region), cycle];
        }
        ++gLine;
        gQuery = llGetNotecardLine(NOTECARD, gLine);
    }

    changed(integer change)
    {
        if (change & CHANGED_OWNER) llResetScript();
        if (change & CHANGED_INVENTORY) load();
        if (gTour)
        {
            if (change & (CHANGED_REGION | CHANGED_TELEPORT)) arrive();
        }
    }

    attach(key id)
    {
        // Taking it off ends the tour, so it cannot surprise you later.
        if (id == NULL_KEY) gTour = FALSE;
    }

    timer()
    {
        llSetTimerEvent(0.0);
        if (gArriving)
        {
            gArriving = FALSE;
            if (gTour) tourStop();
        }
        else closeMenu();
    }
}
