// :SHOW:1
// :CATEGORY:Building
// :NAME:Breakable Wall
// :AUTHOR:Ferd Frederix
// :KEYWORDS:physics PhysX breakable wall bricks DreamGrid
// :CREATED:2026-12-15 23:31:19
// :EDITED:2026-12-22  20:03:42
// :ID:1151
// :NUM:2051
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// Builds a linked brick wall that breaks apart when hit hard by an avatar or object.
// Every brick turns physical and flies away from the hit. Momentum of each hit is reported to the owner.
// :CODE:
// BreakableWallBuilder.lsl - DreamGrid breakable wall test (2026-12-15)
// Builds a brick wall on top of this prim (the base) and links every brick to it.
//
// Setup:
// 1. Make a box 0.5 x 0.25 x 0.25 m. Put BreakableChunk.lsl in it. Name it "Brick".
//    Take it into your inventory.
// 2. Make a base slab, e.g. 4.5 x 0.3 x 0.2 m. Put in it: the "Brick" object,
//    BreakableChunk.lsl and this script.
// 3. Touch the base, answer Yes to the link permission. The wall builds itself,
//    then this script deletes itself. BreakableChunk asks once more (Yes); if no dialog
//    came, reset its script.
// 4. Take a copy of the finished wall into inventory, so you can rez it again
//    after each test.

string  BRICK = "Brick";
integer COLS  = 8;                     // bricks per row
integer ROWS  = 6;                     // rows
vector  SIZE  = <0.5, 0.25, 0.25>;     // brick size: length (x), depth (y), height (z)
float   GAP   = 0.005;                 // small gap so bricks do not start overlapping

integer row;
integer col;
integer total;

vector BrickOffset(integer r, integer c)
{
    // Running bond: every other row shifted by half a brick.
    float shift = 0.0;
    if (r % 2) shift = SIZE.x * 0.5;
    float x = (c - (COLS - 1) * 0.5) * (SIZE.x + GAP) + shift - SIZE.x * 0.25;
    float z = llGetScale().z * 0.5 + SIZE.z * 0.5 + r * (SIZE.z + GAP) + GAP;
    return <x, 0.0, z>;
}

RezNext()
{
    if (row >= ROWS)
    {
        llOwnerSay("Wall built: " + (string)total + " bricks. Builder script removed.");
        llRemoveInventory(llGetScriptName());
        return;
    }
    vector pos = llGetPos() + BrickOffset(row, col) * llGetRot();
    llRezObject(BRICK, pos, ZERO_VECTOR, llGetRot(), 0);
}

default
{
    touch_start(integer n)
    {
        if (llDetectedKey(0) != llGetOwner()) return;
        if (llGetInventoryType(BRICK) != INVENTORY_OBJECT)
        {
            llOwnerSay("Put an object named \"" + BRICK + "\" in this prim first.");
            return;
        }
        llRequestPermissions(llGetOwner(), PERMISSION_CHANGE_LINKS);
    }

    run_time_permissions(integer p)
    {
        if (!(p & PERMISSION_CHANGE_LINKS)) return;
        row = 0; col = 0; total = 0;
        llOwnerSay("Building " + (string)(ROWS * COLS) + " bricks...");
        RezNext();
    }

    object_rez(key id)
    {
        llCreateLink(id, TRUE); // TRUE keeps this base as the root
        ++total;
        if (++col >= COLS) { col = 0; ++row; }
        RezNext();
    }
}
