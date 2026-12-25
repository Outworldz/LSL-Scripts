// :SHOW:1
// :CATEGORY:Notecard Reader
// :NAME:NNP Notecard Name Presets
// :AUTHOR:Laura Ess
// :KEYWORDS:presets notecard name threat level
// :CREATED:2026-12-21 19:10:37
// :EDITED:2026-12-22  20:03:53
// :ID:1165
// :NUM:2075
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Stores large numbers of script presets in the NAMES of notecards instead of their contents.
// llGetInventoryName needs no OSSL threat level, so it works in any region. Includes a template script and full help notecard.
// Credits: Variable Name, Variable Type
// License: CC BY-SA 4.0
// :CODE:
default
{
    state_entry()
    {
        llSay(0, "Hello, Avatar!");
    }
    touch_start(integer total_number)
    {
        llSay(0, "Touched: "+(string)total_number);
    }
}
