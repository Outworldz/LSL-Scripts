// :SHOW:1
// :CATEGORY:Pose Balls
// :NAME:TGLM
// :AUTHOR:Learjeff Innis
// :KEYWORDS:MLP MLPV2 pose balls menu
// :CREATED:2023-05-13 20:30:42
// :EDITED:2026-12-22  20:03:54
// :ID:1179
// :NUM:2126
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// MLPV2 2.3 multi-pose system by Learjeff Innis, based on MLP by Miffy Fluffy: menus, pose balls, positions, sequences and props.
// 15-color balls by Lizz Silverstar.
// Credits: Miffy Fluffy, Lizz Silverstar, Zonax Delorean
// License: BSD
// :CODE:
 
float   Timeout     = 3600.;
key     Owner;

default
{
    state_entry() {
        Owner = llGetOwner();
    }
    
    link_message(integer sender, integer num, string str, key id) {
        
        if (str == "PRIMTOUCH") {
            return;
        }
        
        if (num == 0 && str == "POSEB") {
            llSetTimerEvent(Timeout);
            return;
        }

        if (num == 1 && str == "STOP") {
            llSetTimerEvent(0.);
            return;
        }
    }
    
    timer() {
        llMessageLinked(LINK_THIS, -12002, "STOP", (key)"");
        llSetTimerEvent(0.);
    }
    
    changed(integer change) {
        if ((change & CHANGED_OWNER) && llGetOwner() != Owner) {
            Owner = llGetOwner();
            llSetScriptState(llGetScriptName(), FALSE);
        }
    }
}
