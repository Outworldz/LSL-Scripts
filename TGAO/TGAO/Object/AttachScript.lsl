// :SHOW:1
// :CATEGORY:AO
// :NAME:TGAO
// :AUTHOR:Ziggy Puff
// :KEYWORDS:ZHAO AO animation override
// :CREATED:2023-05-13 20:30:41
// :EDITED:2026-12-22  20:03:54
// :ID:1178
// :NUM:2102
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// ZHAO-II animation overrider: core engine, interface, notecard config loader, color changer and attach scripts.
// Credits: Moeka Kohime, Marcus Gray, Johann Ehrler
// License: GPL
// :CODE:
integer DefaultAttachPoint = ATTACH_HUD_CENTER_2;

default
{
    state_entry()
    {
        llRequestPermissions( llGetOwner(), PERMISSION_ATTACH );
    }
 
    run_time_permissions( integer vBitPermissions )
    {
        if ( vBitPermissions & PERMISSION_ATTACH )     
            llAttachToAvatar( DefaultAttachPoint );     
        else     
            llOwnerSay( "Permission to attach denied" );
    }
 
    on_rez(integer rez)
    {
        if (!llGetAttached())        //reset the script if it's not attached.
            llResetScript();      
    }
 
    attach(key id)
    {
        // The attach event is called on both attach and detach, but 'id' is only valid on attach
        if (id){
            llOwnerSay( "The object is attached to " + llKey2Name(id) );
        }else {
            llOwnerSay( "The object is not attached");
        }
    }
}
