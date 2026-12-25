// :SHOW:1
// :CATEGORY:Scripting
// :NAME:iLSL Impractical LSL Challenge
// :AUTHOR:iLSL challenge
// :KEYWORDS:challenge puzzle http
// :CREATED:2022-03-08 08:01:48
// :EDITED:2026-12-22  20:03:43
// :ID:1157
// :NUM:2060
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Impractical LSL challenge: no variables, one statement per event, no explicit casts.
// Fetches the Second Life homepage data feed and shows it as floating text, all inside expressions.
// :CODE:
/* impractical LSL (iLSL)*/
/* ~ Rules ~
 * - Events may only have 1 statement (denoted by the semicolen ;)
 * - Type casting may not be explicit (You may use a function to type cast, but may not use (string) (integer) (list) etc.... TODO)
 * - Functions may be used but must be written within 1 return statement and must have some return type other than void
 * - Variables/Global Variables are not permitted
 * - All non-standard self written code (pre made function, parameter names, json stored data) must be snake_case_full_word 
 **/
default {
    state_entry() {
        (
            /*FALSE * //Perhaps use this or 0 to zero out this return if moved around...*/ 
            llSetMemoryLimit( (integer) llGetObjectDesc() ) *
            llGetObjectPrimCount( llHTTPRequest("https://api.secondlife.com/datafeeds/homepage.txt", [], "") )   *
            llGetObjectPrimCount( llGetSimulatorHostname() )         
        );
    }
    http_response(key request_id, integer status, list metadata, string body) {
        llSetText( "Currently " + ((string) 
            ( 
                FALSE *
                llGetObjectPrimCount( llGetSimulatorHostname() ) *
                llGetObjectPrimCount( llHTTPRequest("https://api.secondlife.com/datafeeds/homepage.txt", [], "") ) *
                llSetLinkMedia(LINK_THIS, FALSE, [
                    PRIM_MEDIA_WHITELIST, 
                       llJsonSetValue(llJsonSetValue(llJsonSetValue("",
                            ["currently_online"], llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1)),
                            ["most_online"], (string) (
                                (
                                    (
                                        (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) > 
                                        (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST]),["most_online"])
                                    ) * 
                                    (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1)
                                ) + (
                                    (
                                        (
                                            (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) > 
                                            (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, 0, [ PRIM_MEDIA_WHITELIST]),["most_online"])
                                        ) * 
                                        (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) == FALSE
                                    ) *
                                    (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST ]),["most_online"])
                                )
                            )),
                            ["least_online"], (string) (
                                (
                                    (
                                        (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) < 
                                        (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST]),["least_online"])
                                    ) * 
                                    (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1)
                                ) + (
                                    (
                                        (
                                            (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) < 
                                            (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST]),["least_online"])
                                        ) * 
                                        (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) == FALSE
                                    ) *
                                    (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST ]),["least_online"])
                                ) +
                                (
                                    ((
                                        (
                                            (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) < 
                                            (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST]),["least_online"])
                                        ) * 
                                        (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1)
                                    ) + (
                                        (
                                            (
                                                (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) < 
                                                (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST]),["least_online"])
                                            ) * 
                                            (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1) == FALSE
                                        ) *
                                        (integer) llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST ]),["least_online"])
                                    ) == FALSE) * (integer) llGetSubString(body,llSubStringIndex(body,"inworld\n")+8,-1)
                                )
                            )),
                    PRIM_MEDIA_PERMS_INTERACT, PRIM_MEDIA_PERM_NONE,
                    PRIM_MEDIA_PERMS_CONTROL, PRIM_MEDIA_PERM_NONE
            ])
            )) + "nline: " + 
            llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST ]),["currently_online"]) +
                    "\nMost 0nline: " + 
            llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST ]),["most_online"]) +
                    "\nLeast 0nline: " + 
            llJsonGetValue((string) llGetLinkMedia(LINK_THIS, FALSE, [ PRIM_MEDIA_WHITELIST ]),["least_online"]), 
                <1.0,1.0,1.0>, 1.0
        );
    }
}
