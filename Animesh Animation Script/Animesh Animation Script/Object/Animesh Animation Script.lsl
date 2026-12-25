// :SHOW:1
// :CATEGORY:Animation
// :NAME:Animesh Animation Script
// :AUTHOR:Scott Taylor
// :KEYWORDS:animesh animation random
// :CREATED:2023-05-01 15:02:00
// :EDITED:2026-12-22  20:03:31
// :ID:1147
// :NUM:2041
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Plays the animations in an animesh object's inventory one after another, changing every 25 seconds.
// Put the script and some animations in the animesh, and tick Animated Mesh in the edit Features tab.
// :CODE:
// First this script was found exactly as it is minus thsese notes online.
// To make this work, place the script and a few animations in your animesh you want to animate.
// Then with firestorm viewer edit tool, Features tab and checkmark animated mesh.
// This was uploaded by Scott Taylor

integer interval = 25;

list animations;

list GetAnimations()
{
    integer i;
    integer count = llGetInventoryNumber(INVENTORY_ALL);
    list temp_anims;
    for(i = 0; i < count; ++i)
    {
        string name = llGetInventoryName(INVENTORY_ALL,i);
        integer type = llGetInventoryType(name);
        if(type == INVENTORY_ANIMATION)
        {
            temp_anims += name;
        }
    }
    return temp_anims; 
}

StopAnimation()
{
    list anims = GetAnimations();
    integer anim_count = llGetListLength(anims);
    if(anim_count > 0)
    {
        integer i;
        integer count = anim_count;
        for(i = 0; i < count; ++i)
        {
            llStopObjectAnimation(llList2String(anims,i));
        }
    }
}

integer counter;
integer anim_index = 0;

default
{
    state_entry()
    {
        animations = GetAnimations();
        if(llGetListLength(animations) >= 2)
        {            
            llStartObjectAnimation(llList2String(animations,anim_index));
            llSetTimerEvent(interval);
        }
        else
        {
            llOwnerSay("2 animations or more required.");
        }
    }
    changed(integer change)
    {
        if(change & CHANGED_INVENTORY)
        {
            StopAnimation();
            llResetScript();
        }
    }
    timer()
    {
        anim_index = (anim_index + 1) % llGetListLength(animations);
        StopAnimation();
        llStartObjectAnimation(llList2String(animations,anim_index));
    }
}
