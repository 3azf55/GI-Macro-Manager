using System;
using UMM.UI;

static void Check(bool actual, bool expected, string label)
{
    if (actual != expected) throw new Exception(label);
}

Check(WindowMessagePolicy.IsContextMenuRequest(0x007B, -1), true, "keyboard context request");
for (var flags = 0; flags < 16; flags++)
{
    Check(WindowMessagePolicy.IsContextMenuRequest(0x0112, 0xF090 | flags), true, "mouse system menu");
    Check(WindowMessagePolicy.IsContextMenuRequest(0x0112, 0xF100 | flags), true, "keyboard system menu");
    // The filter must preserve close, move, resize, minimize, maximize and restore.
    foreach (var command in new[] { 0xF060, 0xF010, 0xF000, 0xF020, 0xF030, 0xF120 })
        Check(WindowMessagePolicy.IsContextMenuRequest(0x0112, command | flags), false, "ordinary window command");
}
foreach (var message in new[] { 0x000F, 0x0005, 0x004A, 0x00A1, 0x8001, 0x8002 })
    Check(WindowMessagePolicy.IsContextMenuRequest(message, 0xF090), false, "unrelated/bridge message");
Console.WriteLine("PASS: native menu requests and flags are blocked; normal window/bridge commands are preserved.");
