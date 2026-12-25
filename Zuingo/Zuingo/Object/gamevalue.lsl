// :SHOW:1
// :CATEGORY:Games
// :NAME:Zuingo
// :AUTHOR:Tech Guy
// :KEYWORDS:bingo number game jackpot
// :CREATED:2023-05-13 20:30:42
// :EDITED:2026-12-22  20:03:54
// :ID:1182
// :NUM:2135
// :REV:1
// :WORLD:OpenSim
// :DESCRIPTION:
// Zuingo number-grid game: game engine, pattern selector, rounds and points, and a relay to the Zuingo Game Server.
// See New Game Setup for channels to change when copying a game.
// :CODE:
default {
    link_message(integer sender, integer num, string msg, key id) {
        if (num == -1 && msg == "gameOver") llSetTexture("d039e927-7457-4560-b908-7d9d02f8dec1", 3);
        if (num == -1 && msg == "setPicture") llSetTexture((string)id, 3);
    }
}
