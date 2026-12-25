// :SHOW:1
// :CATEGORY:Boat
// :NAME:Ski Boat
// :AUTHOR:Ferd Frederix
// :KEYWORDS:boat ski water ski tow rope HUD vehicle physics PhysX DreamGrid
// :CREATED:2026-12-24 18:02:16
// :EDITED:2026-12-25  09:12:17
// :ID:1187
// :NUM:2152
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Physical boat that tows a water skier. With no driver aboard, the skier drives the boat from a HUD.
// In the boat: boat (root prim), drivers seat (seat prim), ski rope from boat (stern prim), and the Ski Platform object in its Contents.
// In the Ski Platform: skiplatform, ski menu, one ski animation, the tow handle and the HUD.
// In the tow handle: handle. In the HUD root prim: ski hud. The boat also needs a sound named Engine and an animation named sDrive.
// Credits: boat script based in part on TSim Jet Ski by Thomas Ringate. License: GPLv2
// :CODE:
default
{
    state_entry()
    {
        llSitTarget(<0,0,.1>,<0,0,0,1>);
    }
    
    changed(integer what)
    {
        if (what & CHANGED_LINK)
        {
            key avatar = llAvatarOnSitTarget();
            
            if (avatar != NULL_KEY)
            {            
                llMessageLinked(LINK_SET,1,"",avatar);
                llRequestPermissions(avatar, PERMISSION_TRIGGER_ANIMATION);
            }
            else 
            {
                llMessageLinked(LINK_SET,2,"",avatar);  
                 llStopAnimation("sDrive") ;
            }
        }
    }
    
    run_time_permissions(integer perm)
    {
        if (perm & PERMISSION_TRIGGER_ANIMATION)
        {
            llStartAnimation("sDrive");
        }
    }
    
    
}
