// :SHOW:1
// :CATEGORY:Useful Subroutines
// :NAME:Get link names
// :AUTHOR:elayne tamalyn
// :KEYWORDS:
// :CREATED:2021-10-11 13:20:44
// :EDITED:2026-12-22  20:03:43
// :ID:1155
// :NUM:2058
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Function that finds the link numbers of named child prims (health, name and particle prims) once, so the script can use them later.
// :CODE:
integer CharacterNamePrim;
integer CharacterHealthPrim;
integer ClassNamePrim;
integer DeathRingPrim;
integer HealthRingPrim;
integer HandParticlePrim;
integer HealParticlePrim;


GetLinkNames()
{
    integer Loop; 
  for(Loop=1;Loop<=llGetNumberOfPrims();++Loop)
     {
         if(llGetLinkName(Loop)=="CharacterNamePrim")
          { 
      CharacterNamePrim=Loop;
        }
         else if(llGetLinkName(Loop)=="CharacterHealthPrim")
          { 
     CharacterHealthPrim=Loop;
        }
        else if(llGetLinkName(Loop)=="ClassNamePrim")
          { 
      ClassNamePrim=Loop;
        }
       else if(llGetLinkName(Loop)=="DeathRingPrim")
          { 
      ClassNamePrim=Loop;
        }
         else if(llGetLinkName(Loop)=="HealthRingPrim")
          { 
     HealthRingPrim=Loop;
        }
          else if(llGetLinkName(Loop)=="HandParticlePrim")
          { 
        HandParticlePrim=Loop;

        }
           else if(llGetLinkName(Loop)=="HealParticlePrim")
          { 
      HealParticlePrim=Loop;
   
        }
        
}    
}
