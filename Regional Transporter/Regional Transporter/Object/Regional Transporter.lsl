// :SHOW:1
// :CATEGORY:Teleport
// :NAME:Regional Transporter
// :AUTHOR:Laura Ess
// :KEYWORDS:
// :CREATED:2022-12-09 23:04:37
// :EDITED:2026-12-22  20:03:53
// :ID:1172
// :NUM:2089
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Teleport menu for local grid destinations, built from the NAMES of notecards in the object: TPNUM#MENUNAME#SIMNAME#<x,y,z>.
// Revised by Laura Ess, who added the notecard system and effects. Keep the first six lines of the script for attribution.
// License: CC BY 4.0
// :CODE:
// TELEPORTER MENU
// Revised from ORIGINAL uncredited found script.
// December 2022, refomatted and revised by LAURA ESS
// who added the notecard system and some effects. 
// CC BY 4.0 License.  Attribution is the retention of 
// the first SIX lines of this script as is. 

// This script creates a set of teleport menus for local grid destinations
// from the names of notecards in the object's script. Only the name is used,
// not the contents of the notecard(s). 
// The format used is:   TPNUM#{MENUNAME}#{SIMNAME}#{COORDS}
// where...	tpnum      = Sorting prefix usung a 2 digit number
//          {MENUNAME} = menu button Text
//          {SIMNAME}  = name of the Region
//          {COORDS}   = location in the Region transported to
// e.g	TP02#SANDBOX#Local-Sandbox#<128,128,22>" 
// 		TP145#Laura's#Seconds-Rainbow-Haven#<236,322,24>
// 		TP146#Fred's#Seconds-Seabox#<235,47,22>
// Using this method of creating TP menus, you simply create (and rename) 
// notecards for each destination in your grid, and then add the ones you 
// want to the inventory of each TP Menu Prim. To edit the destination list
// edit a master in the avatatar's inventory, then delete the old notecard
// in each TP MENU, and replace it with a copy of the new version.


// TP DEFINITIONS
integer NumNotecards;   // The number of notecards in the Prim's inventory
integer TPLineOK;       // Flags if NoteCard Name has correct format.
integer LoopIndex;      //
string  NotecardName;   //
integer Debug = 0;      // TRUE shows details
integer MenuEntries;	// Number of TP Entries on Menu
list    NotecardParams; // Used to decode notecard names
integer DisplayFace=0;  // Usedto set the face that is updated
list    Menunames;      // Used on Menu Buttons                e.g. SANDBOX
list    Sims;           // Proper Name of Region teleported to e.g. Local-Sandbox
list    Coords;         // location teleported to              e.g. <128,128,22>
integer LoadingDone = FALSE; // Flag for loading Destinations only once

integer DoneTeleport;
string  SimName;		
integer MenuChoices = 9;
integer TotalTPDest;
integer DialogPageCurrent; // Current dialog page number (counting from zero)
integer DialogPageMax;     // Highest page number (counting from zero)
integer DialogChannel;     // Channel used for dialog communications.
key     UserKey;

//// FUNCTIONS ////


// Reads each Notecard, and if formated properly, adds Button text, Sim Names
// and locations to three lists. If there are no properly formatted entries, gives
// an error message.
LoadDestinations(){
    NumNotecards = llGetInventoryNumber(INVENTORY_NOTECARD);
    llSetPrimitiveParams( [ PRIM_GLOW, ALL_SIDES, .00, 
                            PRIM_FULLBRIGHT, 0, FALSE] ) ;
// if TPLineOK = TRUE after tests, process Preset Command
    if (NumNotecards < 1){
		noNotecardsMsg();
    } else {
        // CHECK DESTINATIONS
		MenuEntries =0;
        ChangeFloatingText("LOADING");
        LoopIndex = 0;
        for(; LoopIndex < NumNotecards; ++LoopIndex){
                 TPLineOK = TRUE;
                 NotecardName   = llGetInventoryName(INVENTORY_NOTECARD,LoopIndex);
            list NotecardParams = llParseString2List(NotecardName,["#"],[""]);     // Strings of commands+para
            if (Debug && 1) llOwnerSay((string)LoopIndex+":[" + llDumpList2String(NotecardParams,"],[") + "]");
            // Must have "!," at start of nnline to be recognised as a nnline.
            if (llGetListLength( NotecardParams ) <4 || llGetSubString(NotecardName,0,1)!= "TP"){                  
                
            } else {
                Menunames += llList2String(NotecardParams,1);
                Sims      += llList2String(NotecardParams,2);
                Coords    += llList2Vector(NotecardParams,3);
                MenuEntries++; 
            }
            
        }
		if (MenuEntries==0) noNotecardsMsg();
    }
    if (Debug==TRUE && MenuEntries>0){
        llOwnerSay ("MENU:   "+llDumpList2String(Menunames, " -- "));
        llOwnerSay ("SIMS:   "+llDumpList2String(Sims, " -- "));
        llOwnerSay ("COORDS: "+llDumpList2String(Coords, " -- "));
    }
    LoadingDone = TRUE;
}

// Displays Floating Text
ChangeFloatingText(string statusText){
    llSetText(    llGetObjectName( )+"\n"+llGetObjectDesc()
                + "\n \n"
                + statusText
                + "\n \n \n \n \n \n \n \n \n \n \n \n \n", <1, 1, 0>,1.0);
    if (statusText == "LOADING"){    llSetPrimitiveParams( [ PRIM_GLOW, DisplayFace, 0.05, PRIM_FULLBRIGHT, DisplayFace, FALSE] );} 
    if (statusText == "READY"){        llSetPrimitiveParams( [ PRIM_GLOW, DisplayFace, 0.10, PRIM_FULLBRIGHT, DisplayFace, TRUE] );} 
    if (statusText == "BUSY"){        llSetPrimitiveParams( [ PRIM_GLOW, DisplayFace, 0.10, PRIM_FULLBRIGHT, DisplayFace, FALSE] );} 
    if (statusText == "DONE!"){        llSetPrimitiveParams( [ PRIM_GLOW, DisplayFace, 1.00, PRIM_FULLBRIGHT, DisplayFace, FALSE] );} 
}

noNotecardsMsg(){
	llOwnerSay( "\nNO PROPERLY NAMED NOTECARDS FOUND IN INVENTORY!\n"+
				"You need to add at least one Notecard with the name format of:\n"+
				"   TPNUM#{MENUNAME}#{SIMNAME}#{COORDS}\n"+
				"where...\n"+
				"    TPNUM      = Sorting prefix using a 2-3 digit number\n"+
				"    {MENUNAME} = menu button Text\n"+
				"    {SIMNAME}  = name of the Region\n"+
				"    {COORDS}   = location in the Region transported to\n"+
				"e.g TP02#SANDBOX#Local-Sandbox#<128,128,22>"
			);
}


// Builds Menu Page
BuildMenu(key user){
    // starting offset into action list for current page
    integer start = MenuChoices * DialogPageCurrent;       
    // set up scrolling buttons as needed
    list buttons = [ "<<", " ", ">>" ];
    if (MenuChoices == 10)           buttons = [ "<<", ">>" ];
    else if (MenuChoices > 10)       buttons = []; // No room for paging buttons

    // 'start + MenuChoices -1' might point beyond the end of the list -
    // - but LSL stops at the list end, without throwing a wobbly
    buttons += llList2List(Menunames, start, start + MenuChoices - 1);
    llDialog(user, "\nPage " + (string) (DialogPageCurrent+1) + " of " + (string) (DialogPageMax + 1) + "\n\nSelect Destination", buttons, DialogChannel);
    // If no response in time, return to 'ready' state
    llSetTimerEvent(20);              
}

//// DEFAULT 
default{
    on_rez(integer param){
        llResetScript();
    }

    attach(key id){
        // is a valid key and not NULL_KEY
        if (id){
            llOwnerSay("Personal Teleporter Attaching now.....");
            llResetScript();
        }
    }

    state_entry(){
        // Loads Destinations from Notecards, if not already done
        if (LoadingDone == FALSE) LoadDestinations();
        DoneTeleport=FALSE;
        TotalTPDest = llGetListLength(Sims);
        if (MenuChoices < 1 || MenuChoices > 12){
            llOwnerSay("Invalid 'MenuChoices' - must be 1 to 12");
            return;
        }

        DialogPageMax = (TotalTPDest - 1) / MenuChoices;
        if (MenuChoices > 10){
            DialogPageMax = 0;
            if (TotalTPDest > MenuChoices){
                llOwnerSay("Too many actions in total for this MenuChoices setting");
                return;
            }
        }
        // Unique channel
        DialogChannel = 0x80000000 | (integer) ( "0x" + (string) llGetKey() );
        state READY;
    }
}

//// READY
state READY{
    state_entry(){
        DoneTeleport=FALSE;
        ChangeFloatingText("READY");
        llSetPrimitiveParams( [ PRIM_GLOW, ALL_SIDES, .05, PRIM_FULLBRIGHT, 0, TRUE] ) ;
        // [ PRIM_FULLBRIGHT, integer face, integer boolean ] 

    }
    touch_start(integer total_number){
        UserKey = llDetectedKey(0);
        state BUSY;
    }
}

//// BUSY
state BUSY{
    state_entry(){
        llListen(DialogChannel, "", UserKey, "");                // This listener will be used throughout this state
        DialogPageCurrent = 0;
        BuildMenu(UserKey);                        // Show  Page 0 dialog to current user
    }

    listen (integer chan, string name, key id, string msg){
        // Page change ...
        if (msg == "<<" || msg == ">>"){
            if (msg == "<<")        --DialogPageCurrent;              // Page back
            if (msg == ">>")        ++DialogPageCurrent;              // Page forward
            if (DialogPageCurrent < 0)          DialogPageCurrent = DialogPageMax;     // cycle around pages
            if (DialogPageCurrent > DialogPageMax)   DialogPageCurrent = 0;
            BuildMenu(id);
            return;
        }
        // no action on blank menu button
        if (msg != " "){
            ChangeFloatingText("BUSY");
            list Result;
            Result = [msg];
            integer Index = llListFindList(Menunames, Result);
            string SimName = llList2String(Sims, Index);
            vector TPPosition = llList2Vector(Coords, Index);
            llOwnerSay("Destination: "+msg+"\nCoord: "+(string)TPPosition);
            DoneTeleport=TRUE;
            llSetTimerEvent(5);
            osTeleportAgent(UserKey, SimName, TPPosition, <1,1,1>);
            //llResetScript();
            //state READY;
        }
    }

    timer(){
        if(DoneTeleport==FALSE){
            ChangeFloatingText("BUSY");
        } else {
            ChangeFloatingText("DONE");
            llSetPrimitiveParams( [ PRIM_GLOW, ALL_SIDES, .0 ] ) ;
            llSleep(0.25);
            llSetPrimitiveParams( [ PRIM_GLOW, ALL_SIDES, .3 ] ) ;
            DoneTeleport=FALSE;
        }
        state READY;
    }

    state_exit(){
        llSetTimerEvent(0);          // would be dangerous to leave a dormant timer
    }
}
