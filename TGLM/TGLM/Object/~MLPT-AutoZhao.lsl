// :SHOW:1
// :CATEGORY:Pose Balls
// :NAME:TGLM
// :AUTHOR:Learjeff Innis
// :KEYWORDS:MLP MLPV2 pose balls menu
// :CREATED:2023-05-13 20:30:41
// :EDITED:2026-12-22  20:03:54
// :ID:1179
// :NUM:2111
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// MLPV2 2.3 multi-pose system by Learjeff Innis, based on MLP by Miffy Fluffy: menus, pose balls, positions, sequences and props.
// 15-color balls by Lizz Silverstar.
// Credits: Miffy Fluffy, Lizz Silverstar, Zonax Delorean
// License: BSD
// :CODE:
// MLPV2.2 Add-On example.
// Use a script like this to support xcite, chains, etc.
// This one supports AutoZhao, whic h is a ZHAO variant that turns off
// automatically when you sit.

// LM parameters:
//
//  num = 0 and msg = "POSEB": new pose
//    id = is pose name
//
//  num = -11000: avatar sits
//    msg = ball number (0,1,...), as a string
//    id = avatar who
//
//  num = -11001: avatar unsits
//    msg = ball number (0,1,...), as a string
//    id = avatar who 

integer AutoZhaoChan    = -4200;

string  Pose;
string  Avname;
key     Avkey;

default
{
    link_message(integer from, integer num, string msg, key id) {
        if (msg == "POSEB") {
            Pose = (string)msg;
            return;
        }

        if (num == -11000) {
            // av hopped on, so turn ZHAO off
            llWhisper(AutoZhaoChan, "ZHAO_AOOFF");
            Avkey = id;
            Avname = llKey2Name(id);
        } else if (num == -11001) {
            // av hopped off, so turn ZHAO on
            llWhisper(AutoZhaoChan, "ZHAO_AOON");
            Avkey = NULL_KEY;
            Avname = "";
        } else {
            return;
        }
    }
}
