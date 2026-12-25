// :SHOW:1
// :CATEGORY:Flight Assist
// :NAME:Parachute for OpenSim
// :AUTHOR:Ricardo Sorciere
// :KEYWORDS:
// :CREATED:2026-12-21 19:10:37
// :EDITED:2026-12-22  20:03:53
// :ID:1166
// :NUM:2079
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Parachute attachment for OpenSim 0.9: opens when you fall and detects the ground, no HUD needed.
// Edit the link numbers in llSetLinkPrimitiveParams to hide the parachute prims when not in use. Please do not sell.
// :CODE:
// Author. Ricardo Sorciere
// here is my parachute script working in 0.9 Osgrid or any other grid using 0.9 not working on 0.8
// now I own my own social media network so I hardly have time to login 
// my social media network https://www.chirpsocialnetwork.com/
// please do not sell this script ty.
//no need for a hud parachute detects ground etc.
// note lines with llSetLinkPrimitiveParams(are the link numbers of your parachute that you need to paste here so when not in use it hides //prims etc.
//llPushObject play with this numbers to get a better wind push function..so far working great.

float f_SlowDown = 0.5;
integer CHANNEL = 155;

displayChute(float alpha)
{
    llSetLinkPrimitiveParams(12,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(13,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
    llSetLinkPrimitiveParams(14,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(15,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
    llSetLinkPrimitiveParams(16,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
    llSetLinkPrimitiveParams(17,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
    llSetLinkPrimitiveParams(18,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(19,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(21,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(22,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(23,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(24,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(25,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
llSetLinkPrimitiveParams(26,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
    llSetLinkPrimitiveParams(20,[PRIM_COLOR, ALL_SIDES,<1,1,1>, alpha ]);
}

integer calculateGroundDistance()
{
    vector pos = llGetPos();
    float ground = llGround(pos);
    float distance = llRound(pos.z-ground);
    if (distance <= 500)
    {
        if (distance >= 450)
        {
            state deployed;
        }
    }
    return (integer)distance;
}

displayGroundDistance()
{
    llSetText("Distance to Ground: " + (string)calculateGroundDistance(),<0,1,0>,1);
}



default
{
    attach(key id)
    {
        if(id)
        {
            state attached;
        }
    }
}


state attached
{
    state_entry()
    {
        displayChute(0);
        llSetTimerEvent(1);
        llRequestPermissions(llGetOwner(), PERMISSION_TRIGGER_ANIMATION);
        llPreloadSound( "parachute" );

    }

    attach(key id)
    {
        if(id==NULL_KEY)
        {
            state default;
        }
    }

    timer()
    {
        if(  (llGetAgentInfo(llGetOwner()) & AGENT_IN_AIR) &&
            !(llGetAgentInfo(llGetOwner()) & AGENT_FLYING) )
            {
                state falling;
            }
        displayGroundDistance();
    }
}

state falling
{
    state_entry()
    {
        llSetTimerEvent(1);
    }

    timer()
    {
        integer dist = calculateGroundDistance();

        if( (dist<500) && (dist>450) )
            state deployed;
        displayGroundDistance();
    }

    attach(key id)
    {
        if(id==NULL_KEY)
        {
            state default;
        }
    }
}

state deployed
{
    state_entry()
    {
        llTriggerSound("parachute",1);
        displayChute(1);
        llSetTimerEvent(0.1);
        llStopAnimation("falldown");
        llStartAnimation("hover");
        llSleep(f_SlowDown);
    }

    timer()
    {
        // on the ground
        if (    !(llGetAgentInfo(llGetOwner()) & AGENT_IN_AIR) &&
            !(llGetAgentInfo(llGetOwner()) & AGENT_FLYING) )
            {
                llStopAnimation("hover");
                state attached;
            }

        // started flying
        if( llGetAgentInfo(llGetOwner()) & AGENT_FLYING)
        {
            llStopAnimation("hover");
            state attached;
        }

        vector v = llGetVel();
        if( v.z < -7 )
        {
            llPushObject(llGetOwner(), <40,10,90>, ZERO_VECTOR, TRUE);
llTakeControls(CONTROL_FWD | CONTROL_BACK | CONTROL_DOWN | CONTROL_UP | CONTROL_RIGHT | CONTROL_LEFT | CONTROL_ROT_RIGHT | CONTROL_ROT_LEFT, TRUE, FALSE);
llSleep(f_SlowDown);

        }

        displayGroundDistance();
    }

    attach(key id)
    {
        if(id==NULL_KEY)
        {
            llStopAnimation("hover");
            state default;
        }
    }
}
