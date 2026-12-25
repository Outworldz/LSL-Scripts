// :SHOW:1
// :CATEGORY:AO
// :NAME:TGAO
// :AUTHOR:Ziggy Puff
// :KEYWORDS:ZHAO AO animation override
// :CREATED:2023-05-13 20:30:41
// :EDITED:2026-12-22  20:03:54
// :ID:1178
// :NUM:2101
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// ZHAO-II animation overrider: core engine, interface, notecard config loader, color changer and attach scripts.
// Credits: Moeka Kohime, Marcus Gray, Johann Ehrler
// License: GPL
// :CODE:
integer TotalTouched = 0;
default
{
    state_entry()
    {
        
    }
    
    touch(integer num){
       TotalTouched = TotalTouched + num;
       if(TotalTouched>1){
           return;
        }
       llMessageLinked(LINK_ROOT, 0, "TOGVIS", "");
    }
    
    touch_end(integer num){
        TotalTouched = 0;
    }
}
