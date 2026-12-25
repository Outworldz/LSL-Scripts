// :SHOW:1
// :CATEGORY:Notecard Reader
// :NAME:NNP Notecard Name Presets
// :AUTHOR:Laura Ess
// :KEYWORDS:presets notecard name threat level
// :CREATED:2026-12-21 19:10:37
// :EDITED:2026-12-22  20:03:53
// :ID:1165
// :NUM:2078
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Stores large numbers of script presets in the NAMES of notecards instead of their contents.
// llGetInventoryName needs no OSSL threat level, so it works in any region. Includes a template script and full help notecard.
// Credits: Variable Name, Variable Type
// License: CC BY-SA 4.0
// :CODE:
// GLOBAL VARIABLES
integer loadingFlag;

// NNP OpenSim Presets System © 2025 by Laura Ess is licensed
// under CC BY-SA 4.0. To view a copy of this license, visit
// https://creativecommons.org/licenses/by-sa/4.0/.

//\\ PRESET VARIABLES - PRESET EXAMPLES
//   Define each Preset variable here
//   These examples are referenced later in the Template
//   and are traken from the PRESETS HELP

// [DEBUG]
    integer LoadingFlag;// toggle for Loading details
// [CONTROL]
    string  AVnames;    // Indivual avatars with crew access
    string  GroupName;  // Which Group owns the object
    string  Security;   // Who can access the controls?
// [ECHO]
    integer EchoFlag;   // Which actions to echo to chat
// [FLOAT]
    string  FloatLines;// what's shown in floating text
// [ID]
    integer TOid;       // ID number, 01 to 99
    string  TOname;     // Descriptive name
    integer RegionCode; // four digit number
// [PATHS]
    list    PathList;   // code for pathway
    list    NameList;   // name of controller
// [CONFIG]
    string  RelayMode;  // SHOUT/SAY/WHISPER/REGION
    string  TOtype;     // switch/button/light

// OTHER GLOBALS
    integer TOchannell;  // channell number for messages
    string  cornerStr;
    string  Base;


// Conversts Region Corner to 4 digit code
string GridCorner(){
    vector  corner = llGetRegionCorner();
    integer xxxx   = (integer)corner.x/256;
    integer yyyy   = (integer)corner.y/256;
    string  xx     = (string)(xxxx%100); if(llStringLength(xx)==1) xx="0"+xx;
    string  yy     = (string)(yyyy%100); if(llStringLength(yy)==1) yy="0"+yy;
    string  xxyy   = xx+yy;
    return  xxyy;
}

showVariables(){
    llOwnerSay( "VARIABLES\n"
    +"\nAVnames: "+     (string)AVnames
    +"\nEchoFlag: "+    (string)EchoFlag
    +"\nFloatLines: "+ (string)FloatLines
    +"\nGroupName: "+   (string)GroupName
    +"\nLoadingFlag: "+ (string)LoadingFlag
    +"\nPathList: ["+    llDumpList2String( PathList, "][" )+"]"
    +"\nNameList: ["+    llDumpList2String( NameList, "][" )+"]"
    +"\nRegionCode: "+  (string)RegionCode
    +"\nRelayMode: "+   (string)RelayMode
    +"\nSecurity: "+    (string)Security
    +"\nTOid: "+        (string)TOid
    +"\nTOname: "+      (string)TOname
    +"\nTOtype: "+      (string)TOtype
    +"\ncornerStr: "+   cornerStr
    +"\nTOchannell:"+   (string)TOchannell
    );
}

// DEFAULT STATE
default{

    state_entry(){
        //  PRESETS LOADING - START
        // This version uses state_entry to run

        //
        // local variables to run notecard name reading loop
        integer LoopIndex;
        string  NotecardName;
        integer FormatOK;
        integer NumNotecards = llGetInventoryNumber(INVENTORY_NOTECARD);
        // Only do loop if there are some notecards
        if (NumNotecards > 1) {
            if(loadingFlag=1) llOwnerSay("\n\n\tLOADING!");
            LoopIndex = 0;
            for(; LoopIndex < NumNotecards; ++LoopIndex){
                FormatOK        = TRUE;
                NotecardName    = llGetInventoryName(INVENTORY_NOTECARD,LoopIndex);
                if (loadingFlag=1) llSay(0,(string)LoopIndex+"=> "+NotecardName+" <=");
                integer TagStart    = llSubStringIndex(NotecardName,"[");
                integer TagEnd      = llSubStringIndex(NotecardName,"]");
                integer SortCol     = llSubStringIndex(NotecardName,":");
                integer CommentCode = llSubStringIndex(NotecardName,"::");
                // Check PRESET formatting
                if(CommentCode>-1)   FormatOK = FALSE;  // has comment code ::
                if(TagStart<0)       FormatOK = FALSE;  // no [
                if(TagEnd<0)         FormatOK = FALSE;  // no ]
                if(TagEnd<=TagStart) FormatOK = FALSE;  // ] is before [
                if (FormatOK == TRUE) {
                    string data0;    string data1;    string data2;   string data3;
                    string data4;    string data5;    string data6;   string data7;
                    // change start of data
                    if(SortCol>TagEnd)TagEnd=SortCol;
                    string  PresetTAG = llToUpper( llGetSubString(NotecardName,TagStart+1,TagEnd-1) );
                    string  DataRaw   = llGetSubString(NotecardName,TagEnd+1,-1);
                    // Trim Blanks
                            PresetTAG = llStringTrim( PresetTAG, STRING_TRIM);
                            DataRaw   = llStringTrim( DataRaw, STRING_TRIM_HEAD);
                            if (loadingFlag=1) llSay(0,"\t ["+PresetTAG+" : "+DataRaw+"]");
                    list   strList =     llParseString2List( DataRaw, [";"], [" "] );
                    // Only process presets with a tag and data
                    if (PresetTAG!="" && DataRaw!=""){
                        // single or multi preset line?
                        if (llSubStringIndex(DataRaw,";")>0){
                            list presetList = llParseString2List(DataRaw,[";"],[ ]);
                            data0 = llList2String(presetList,0);
                            data1 = llList2String(presetList,1);
                            data2 = llList2String(presetList,2);
                            data3 = llList2String(presetList,3);
                            data4 = llList2String(presetList,4);
                            data5 = llList2String(presetList,5);
                            data6 = llList2String(presetList,6);
                            data7 = llList2String(presetList,7);
                        } else {
                            data0 = DataRaw;
                        }

                        // EXAMPLE PARSING SCRIPTS ~~~~~~~~~~~~
                        // These examples match examples in the
                        // the PRESETS HELP file
                        if(PresetTAG=="DEBUG")   loadingFlag    = (integer)data0;

                        if(PresetTAG=="CONTROL"){
                            AVnames   = data0;
                            GroupName = data1;
                            Security  = data2;
                        }
                        if(PresetTAG=="ECHOTAGS")   EchoFlag    = (integer)data0;
                        if(PresetTAG=="FLOATLINES") FloatLines = data0;
                        if(PresetTAG=="ID"){
                            TOid   = (integer)data0;
                            TOname = data1;
                        }
                        if(PresetTAG=="PATHS"){
                            PathList = PathList + [data0];
                            NameList = NameList + [data1];
                        }
                        if(PresetTAG=="CONFIG"){
                            RelayMode    = llToUpper(data0);
                            TOtype       = llToLower(data1);
                            cornerStr    = data2;
                        }

                    } // TAG and DataRaw have content
                } else {
                    if (loadingFlag=1)  llOwnerSay("COMMENT "+ NotecardName);


                }// IF FORMAT OK
            } // Notecard Loop
        } // IF NOTECARDS

        //\\ POST LOADING ADJUSTMENTS
        // Make Changes here to presets`

        // Get TOchannell from Base
        integer tempInt = (integer)cornerStr;
        if (cornerStr=="" || tempInt==0){
            Base = GridCorner();
        } else {
            Base = llGetSubString( "0000"+(string)tempInt, -4, -1);

        }
        Base = "-"+"4"+Base+(string)TOid;
        TOchannell = (integer)Base;

            state RUNNING;

        //  PRESETS LOADING - END

    } // STATE ENTRY

    on_rez(integer iRezParameter){
        llResetScript();
    }
} // DEFAULT




// wait for message or touch and take action
state RUNNING{
    state_entry(){
        llOwnerSay("\nLOADING Finished\n\nNow in RUNNING state\n\n"+
                   "Touch to show Presets."
        );
    }

        touch_start(integer total_number)
    {
        showVariables();
    }

}
