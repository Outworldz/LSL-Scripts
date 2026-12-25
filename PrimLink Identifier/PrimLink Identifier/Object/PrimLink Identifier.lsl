// :SHOW:1
// :CATEGORY:Prim
// :NAME:PrimLink Identifier
// :AUTHOR:Wiccy Shackleton
// :KEYWORDS:
// :CREATED:2024-07-30 11:32:19
// :EDITED:2026-12-22  20:03:53
// :ID:1169
// :NUM:2086
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Names (or describes) every child prim "Link X" with its real link number, or reads them out with llOwnerSay.
// Works around the Firestorm editor showing the wrong link order.
// :CODE:
/*Prim Link-order identifier to work around the Firestorm Editor bug:
This script renames or re-describes all child prims with their actual link number in the following format:  "Link X" where X is the link number.   Handy for scripters to identify the correct link order of a linkset when using Firestorm viewer (all versions up to current).  Can be set to write to the prim's name OR description,  or to simply read it out using llOwnerSay();
*/

/*
WARNING:  THIS SCRIPT WILL OVERWRITE ALL CHILD PRIM NAMES OR DESCRIPTIONS.   USE AT YOUR OWN RISK.
*/

//the enums - do not touch these values.
    integer STORE_TO_NAME = 1; //writes the link number to the prim's name.
    integer STORE_TO_DESC = 2; //writes the link number to the prim's description.
    integer STORE_TO_CHAT = 3; //does not store the link numbers,  instead, it writes it to local chat, in a verbose manner to help you indentify the prim without overwriting the name or description where data might be stored.

//change this setting to your desired mode if required:
    integer STORE_MODE = STORE_TO_CHAT;
    
default
{
    state_entry()
    {
        integer y = llGetNumberOfPrims() + 1;
        integer x = 1;
        for (x = 2; x < y; x++) {
            if (STORE_MODE == STORE_TO_NAME) llSetLinkPrimitiveParamsFast(x,[PRIM_NAME, "Link " + (string)x]);
            else if (STORE_MODE == STORE_TO_DESC) llSetLinkPrimitiveParamsFast(x,[PRIM_DESC, "Link " + (string)x]);
            else if (STORE_MODE == STORE_TO_CHAT){
                list dets = llGetLinkPrimitiveParams(x,[PRIM_NAME, PRIM_DESC]);
                llOwnerSay("Prim name:" + llList2String(dets,0) + ", Prim description: " + llList2String(dets,1) + ", Link number: " + (string)x);
                llSleep(1); //lets prevent chat throttling by the region by limiting reports to 1 per second
            }
            else llOwnerSay("You have set STORE_MODE wrong.  Fix this to one of the accepted values and recompile to continue.");
        }
    }
    on_rez(integer p)
    {
        llResetScript();
    }
}
