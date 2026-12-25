// :SHOW:1
// :CATEGORY:HoverText
// :NAME:XyText
// :AUTHOR:Xylor Baysklef
// :KEYWORDS:text display prim XyText
// :CREATED:2023-05-13 20:30:42
// :EDITED:2026-12-22  20:03:54
// :ID:1181
// :NUM:2128
// :REV:1
// :WORLD:Second Life, OpenSim
// :DESCRIPTION:
// XyText: displays text on prim faces using textures of 2-character combinations, with a changer script that sends it the text.
// :CODE:
default
{
    on_rez(integer y)
    {
        llMessageLinked(LINK_SET, 281000, "", "''''");
    }
    state_entry()
    {
        llMessageLinked(LINK_SET, 281000, "", "''''");
    }

}
