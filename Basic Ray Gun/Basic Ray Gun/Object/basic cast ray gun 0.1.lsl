// :SHOW:1
// :CATEGORY:Weapons
// :NAME:Basic Ray Gun
// :AUTHOR:elayne tamalyn
// :KEYWORDS:
// :CREATED:2021-10-12 08:30:25
// :EDITED:2026-12-22  20:03:42
// :ID:1149
// :NUM:2043
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Single-prim fireball ray gun with health points and a fall animation. Drop the script in a prim and go.
// :CODE:
//Elayne tamalyn's  basic  cast ray gun.
//set up to be used in  a single prim, drop the script and go.




//Static Variables;
key FireBallTexture = "732255cf-ffd1-a668-61f8-2a61c0d5a092";  
key SoundOption = "8191bab4-c03d-154e-317a-ffb3302ee035" ;
 
string Pointing ="pointing";   //must be in inventory
string AnimFall="Fall Forward";   // animations must be in inventory;
 
  integer HealthPoints= 20;
  float attack_range = 27.0;
integer  FireControl = FALSE;
integer  Dead =FALSE;
    
 //To be defined, Globally stored Variables;
  integer perm;
 integer gPermFlags;
 integer  gControlFlags;
 integer OwnerChannel;
 integer OwnerListen;
 integer ListenReaction;

 key  OwnerKey;
 key   target;
 string  OwnerName;
 list FireBallParam =[];        
list target_parameters =[];   

   AvatarAttack()
{
        vector start =llGetCameraPos()+<1,0,0>*llGetCameraRot();
        vector end = start+ <attack_range, 0.0, 0.0>*llGetCameraRot();
        list results = llCastRay(start, end,[RC_REJECT_TYPES, RC_REJECT_LAND | RC_REJECT_PHYSICAL ,RC_DETECT_PHANTOM,FALSE,  RC_MAX_HITS,1]);
         target = llList2Key(results,0);      
            
            
           if (0 == llList2Integer(results, -1))
               {
              llOwnerSay("miss");
              return; 
                }
         
  else  if(0 < llList2Integer(results, -1))
            {
             target_parameters = [ PSYS_SRC_TARGET_KEY, target];    
             llStartAnimation(Pointing);
             llPlaySound(SoundOption,1.0);
             llLinkParticleSystem(LINK_THIS,FireBallParam + target_parameters );
             integer   target_channel=(integer)("0x" + llGetSubString((string)target,0,7)); //unique listen channel for any avatar that runs this.
             llOwnerSay("Blasted" + llKey2Name(target));
             llRegionSayTo( target,target_channel,"Blast");
       
            }
} 
 
 
  StartUp()
  
  {
      gPermFlags = PERMISSION_TRIGGER_ANIMATION | PERMISSION_TAKE_CONTROLS | PERMISSION_TRACK_CAMERA; 
     gControlFlags = PERMISSION_TRIGGER_ANIMATION | PERMISSION_TAKE_CONTROLS | PERMISSION_TRACK_CAMERA;
      perm = llGetPermissions();
      OwnerKey= llGetOwner();
       OwnerName= llKey2Name(OwnerKey);   
       OwnerChannel=(integer)("0x" + llGetSubString((string)OwnerKey,0,7));
           llLinkParticleSystem(LINK_SET,[] );  
     OwnerListen = llListen(OwnerChannel, "", "", "");  
        // GetLinkNames();
          if ( llGetAttached() )
               llRequestPermissions(OwnerKey, gPermFlags);
         
      }
    
default
{
    state_entry()
    {
        
          StartUp();
        
      FireBallParam=  [  // start of particle settings     //particle trick,its speedier to load these in state entry.
           // Texture Parameters:
           // PSYS_SRC_TARGET_KEY, target ,
           PSYS_SRC_TEXTURE,FireBallTexture, 
           PSYS_PART_START_SCALE, <0.2,.2,FALSE>,  PSYS_PART_END_SCALE, <2.0,4.0, FALSE>, 
           PSYS_PART_START_COLOR, <0.5,0.5,1>,    PSYS_PART_END_COLOR, <1,1,1>, 
           PSYS_PART_START_ALPHA, (float).8,            PSYS_PART_END_ALPHA, (float)1,   
           // Production Parameters:
           PSYS_SRC_BURST_PART_COUNT, (integer)2, 
           PSYS_SRC_BURST_RATE, (float)0.8,  
           PSYS_PART_MAX_AGE, (float).5, 
           PSYS_SRC_MAX_AGE,(float) 0.2,  
           // Placement Parameters:
           PSYS_SRC_PATTERN, (integer)2, // 1=DROP, 2=EXPLODE, 4=ANGLE, 8=ANGLE_CONE,
           
           // Placement Parameters (for any non-DROP pattern):
           PSYS_SRC_BURST_SPEED_MIN, (float).1,   PSYS_SRC_BURST_SPEED_MAX, (float).1, 
        // PSYS_SRC_BURST_RADIUS, 0.0,
        
           // Placement Parameters (only for ANGLE & CONE patterns):
           PSYS_SRC_ANGLE_BEGIN, (float) .03*PI,     PSYS_SRC_ANGLE_END, (float)0.00*PI,  
        // PSYS_SRC_OMEGA, <0,0,0>, 
        
           // After-Effect & Influence Parameters:
           PSYS_SRC_ACCEL, <0.0,0.0,0.0>,  
        // PSYS_SRC_TARGET_KEY,      llGetLinkKey(llGetLinkNumber() + 1),       
              
           PSYS_PART_FLAGS, (integer)( 0         // Texture Options:     
                                | PSYS_PART_INTERP_COLOR_MASK   
                                | PSYS_PART_INTERP_SCALE_MASK   
                                | PSYS_PART_EMISSIVE_MASK   
                              | PSYS_PART_FOLLOW_VELOCITY_MASK
                                                  // After-effect & Influence Options:
                                | PSYS_PART_WIND_MASK            
                                | PSYS_PART_BOUNCE_MASK          
                             // | PSYS_PART_FOLLOW_SRC_MASK     
                            | PSYS_PART_TARGET_POS_MASK     
                             // | PSYS_PART_TARGET_LINEAR_MASK   
                            )                 
        ];
    }  
    
     attach(key id)
    {
        if (id)     // is a valid key and not NULL_KEY
        {
            // OwnerKey= llGetOwner();
            // llRequestPermissions(OwnerKey, gPermFlags);
        }
        else
        {
          llReleaseControls();
        }
    }
 on_rez(integer start_param)
    {
        llResetScript();
    }
 
    changed(integer change)
    {
        if (change & CHANGED_OWNER)
        {
            llResetScript();
        }
        
    }    
    run_time_permissions(integer perm)
    {
        if ((perm & gPermFlags) == gPermFlags)
       {
           llTakeControls(CONTROL_ML_LBUTTON, TRUE, FALSE);
         //  llOwnerSay("Enter Mouselooks and click to fire.");
       }
    } 
     listen(integer channel, string name, key id, string msg)
    {  
   key   AttackerKey = id;
     if(Dead==FALSE)
     {
     if(msg=="Blast")
      {
           if(HealthPoints >=1)
           {
           llStartAnimation(AnimFall);
             llPushObject(llGetOwner(), <-80,0,20>*llGetRot(),ZERO_VECTOR, FALSE); // your own push works in no push sims
             HealthPoints -=1;
              llSay( 0, OwnerName +" was Blasted by"+ llKey2Name(llGetOwnerKey(AttackerKey)) +    " and has " +(string) HealthPoints  +" HealthPoints left");
              llSetTimerEvent(2);
            }
            
            else if (HealthPoints <=0)
              {
                  Dead=TRUE;
                   llTakeControls( gControlFlags,TRUE, FALSE);  //this makes your character unmovable;
                   llSay(0, OwnerName + " has feinted");
                   llSetTimerEvent(5);
                }
        }}
       if(msg=="Dead")
        
        {
            Dead=TRUE;
          llTakeControls( gControlFlags,TRUE, FALSE); 
          
        llSay(0,OwnerName+" has fainted");        
        FireControl=FALSE;
        llStartAnimation(AnimFall);   
          llSetTimerEvent(5);  
        }
        
        if (msg =="Alive")
        {
             FireControl=TRUE;
           HealthPoints=50;
          llTakeControls(CONTROL_ML_LBUTTON, TRUE,TRUE);  // Revokes  the takecontrols that prevents movement. restores mouselook attack
          llStopAnimation(AnimFall);  
          llSay(0,OwnerName + " has revived");  
        }
    
     }
  control(key owner, integer level, integer edge)
    {
     
       if (~level & edge & CONTROL_ML_LBUTTON )
          
          {
           if (FireControl ==FALSE)
           
            {
        AvatarAttack();
        
       llSetTimerEvent(2);
        FireControl=TRUE;
        
          }    
}       
 }   
 timer()
 {
     if (FireControl==TRUE || Dead==FALSE)
      {
       llStopAnimation(Pointing); 
       llStopAnimation(AnimFall); 
       llSetTimerEvent(0);
       llLinkParticleSystem(LINK_THIS, []);
         FireControl=FALSE;
        
        }
       else if (Dead==TRUE)
        {
          llLinkParticleSystem(LINK_THIS, []);
          HealthPoints=20;
          FireControl =FALSE;
          Dead=FALSE;
          llOwnerSay(OwnerName + " Revied");  
          llSetTimerEvent(0);
        }
    } 
    
}    
