// :SHOW:1
// :CATEGORY:AO
// :NAME:TGAO
// :AUTHOR:Ziggy Puff
// :KEYWORDS:ZHAO AO animation override
// :CREATED:2023-05-13 20:30:41
// :EDITED:2026-12-22  20:03:54
// :ID:1178
// :NUM:2103
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// ZHAO-II animation overrider: core engine, interface, notecard config loader, color changer and attach scripts.
// Credits: Moeka Kohime, Marcus Gray, Johann Ehrler
// License: GPL
// :CODE:
default
{
    link_message( integer _sender, integer _num, string _message, key _id) 
    {    
        // Coming from an interface script
        if ( _message == "ZHAO_AOON" ) {
            llSetColor(<0.2,1,0.2>, ALL_SIDES);
        } else if ( _message == "ZHAO_AOOFF" ) {
            llSetColor(<1,0.2,0.2>, ALL_SIDES);
        }
    }
}
