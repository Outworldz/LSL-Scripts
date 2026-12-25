// :SHOW:1
// :CATEGORY:AO
// :NAME:TGAO
// :AUTHOR:Ziggy Puff
// :KEYWORDS:ZHAO AO animation override
// :CREATED:2023-05-13 20:30:41
// :EDITED:2026-12-22  20:03:54
// :ID:1178
// :NUM:2100
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// ZHAO-II animation overrider: core engine, interface, notecard config loader, color changer and attach scripts.
// Credits: Moeka Kohime, Marcus Gray, Johann Ehrler
// License: GPL
// :CODE:
vector test;
rotation rot;
integer hidden = FALSE;
default
{
    state_entry()
    {

    }
    
    link_message(integer sender, integer num, string msg, key id){
        if(msg=="TOGVIS"){
            if(hidden){
//            test.x = 0;
//            test.z = 0;
//            test.y = -0.5 * PI;
//            rot = llEuler2Rot(test);
              rot = llEuler2Rot(<0.000000,-1.570796,0.000000>);
              llSetLocalRot(rot);
            }else if(!hidden){
                llSetLocalRot(ZERO_ROTATION);
            }
            hidden = !hidden;
        }
    }
}
