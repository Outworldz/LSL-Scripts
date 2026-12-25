// :SHOW:1
// :CATEGORY:Games
// :NAME:Zuingo
// :AUTHOR:Tech Guy
// :KEYWORDS:bingo number game jackpot
// :CREATED:2023-05-13 20:30:42
// :EDITED:2026-12-22  20:03:54
// :ID:1182
// :NUM:2133
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Zuingo number-grid game: game engine, pattern selector, rounds and points, and a relay to the Zuingo Game Server.
// See New Game Setup for channels to change when copying a game.
// :CODE:
list lBlues = [   22730431 //E
                , 32772191 //N
                , 18157905 //X
                ,  7509183 //P
                , 31119031 //S
                ,  1113121 //T
                , 22369621 //1010101 etc...
                ];

default {
    link_message(integer sender, integer num, string msg, key id) {
        if (msg == "getblues") {
            llMessageLinked(LINK_THIS, llList2Integer(lBlues, (integer)llFrand( llGetListLength(lBlues)-1 )), "setblues", id); //comment this line and uncomment next line for testing
        }
    }
}
