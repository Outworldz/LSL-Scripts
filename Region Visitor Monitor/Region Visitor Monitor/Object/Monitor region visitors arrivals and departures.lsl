// :SHOW:1
// :CATEGORY:Security
// :NAME:Region Visitor Monitor
// :AUTHOR:Abaddon Darkness
// :KEYWORDS:visitor arrivals departures IM
// :CREATED:2023-11-24 02:32:25
// :EDITED:2026-12-22  20:03:53
// :ID:1171
// :NUM:2088
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Scans the region every few seconds and IMs the owner (or a list of keys) when visitors arrive and leave.
// A working version, modified by Abaddon Darkness, of a script from the Second Life forums.
// :CODE:
//A modified working version by Abaddon Darkness @ hg.spes.gr:80 of the script found at https://community.secondlife.com/forums/topic/449657-notify-when-visitor-arrives-and-leaves-area/

float timer_interval = 10.0; // how often to scan the area
list im_recipients = []; // a list of the keys of the people who will get IMed, if blank owner is set
list current_visitors; // keeps a list of current and previous people who were in the area, global values to preserve them between scans
list previous_visitors;
string region_name;

default
{
    on_rez ()
    {
        llResetScript();
    }

    changed (integer changed)
    {
        if (changed & CHANGED_OWNER)
        {
            llResetScript();
        }
    }

    state_entry ()
    {
        if (im_recipients == [])
        {
            im_recipients = llGetOwner();
        }
        region_name = llGetRegionName();
        llSetTimerEvent (timer_interval); // start the timer (and wait for it to trigger)
    }

    timer ()
    {
        list arrivals;
        list departures;
        integer count;

		current_visitors = llGetAgentList (AGENT_LIST_PARCEL, []); // get the list of who's here now

        count = llGetListLength (current_visitors);
        while (count) // for each current visitor (if any), working backwards through the list (beacuse it's easier)
        {
            key visitor = llList2Key (current_visitors, --count); // decrement the counter (to convert it to a list index, and also set it up for the while loop test next iteration) and get the visitor's key
            if (llListFindList (previous_visitors, [visitor]) == -1) // are they in the list of people who were here last time?
            {
                arrivals += llGetDisplayName (visitor); // if not, add their name to the list of new arrivals
                llInstantMessage (im_recipients, "Arrival of " + visitor + " at " + region_name);
            }
        }

        count = llGetListLength (previous_visitors);
        while (count) // for each visitor who was here last time
        {
            key visitor = llList2Key (previous_visitors, --count);
            if (llGetAgentSize (visitor) == ZERO_VECTOR)
            {
                departures += llGetDisplayName (visitor); // if not, add their name to the list of departures
                llInstantMessage (im_recipients, "Departure of " + visitor + " from " + region_name); // Note that avatar names not present can not be resolved
            }
        }

        previous_visitors = current_visitors; // save the list of current visitors for next time;
    }
}
