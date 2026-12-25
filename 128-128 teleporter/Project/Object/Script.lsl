// :SHOW:1
// :CATEGORY:Teleport
// :NAME:128-128 teleporter
// :AUTHOR:Ferd Frederix
// :KEYWORDS:
// :CREATED:2026-04-10 18:30:22
// :EDITED:2026-12-22  20:03:31
// :ID:1146
// :NUM:2040
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Place at 128,128. Set the destination vector in description. when an avatr lands at 128,128 this will send them to the destination
// :CODE:

vector LANDING = <128,128,32>;  // Edit this for where they land

 key avatarkey;
 
 default
{
    state_entry()
    {
        llVolumeDetect(FALSE);
        llVolumeDetect(TRUE);
    }
    collision_start(integer n)
    {
        llOwnerSay("Avatar Arriving:" + llDetectedName(0));
        avatarkey = llDetectedKey(0);
        osForceOtherSit(avatarkey, llGetKey());
    } 

    changed(integer what) {
        if (what & CHANGED_LINK) {
            llSetRegionPos(llGetObjectDesc());
            llUnSit(avatarkey);
            llSetRegionPos(LANDING);
            llResetScript();
        }
    }
}
