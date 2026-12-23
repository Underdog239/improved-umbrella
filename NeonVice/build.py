#!/usr/bin/env python3
"""Build NeonVice.rbxlx — a publishable Roblox place file from the Luau sources."""
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"
OUT = ROOT / "NeonVice.rbxlx"

REFS = 0


def ref() -> str:
    global REFS
    REFS += 1
    return f"RBX{REFS}"


def item(cls: str, name: str, props: str = "", children: str = "") -> str:
    r = ref()
    p = f"<string name=\"Name\">{escape(name)}</string>{props}"
    return (
        f'<Item class="{escape(cls)}" referent="{r}">'
        f"<Properties>{p}</Properties>{children}</Item>"
    )


def source_prop(text: str) -> str:
    assert "]]>" not in text, "CDATA terminator in source"
    return f"<ProtectedString name=\"Source\"><![CDATA[{text}]]></ProtectedString>"


def script_node(cls: str, name: str, file: Path) -> str:
    return item(cls, name, source_prop(file.read_text(encoding="utf-8")))


def remotes() -> str:
    names = ["RE_Event", "RE_Camera", "RE_Weapon", "RE_Prompt", "RE_Dialogue"]
    nodes = [item("RemoteEvent", n) for n in names]
    nodes.append(item("RemoteFunction", "RF_API"))
    return item("Folder", "Remotes", "", "".join(nodes))


def main():
    shared = [
        script_node("ModuleScript", p.stem, p)
        for p in sorted((SRC / "shared").glob("*.lua"))
    ]
    server_modules = [
        script_node("ModuleScript", p.stem, p)
        for p in sorted((SRC / "server").glob("*.lua"))
        if p.name != "Main.server.lua"
    ]
    client_modules = [
        script_node("ModuleScript", p.stem, p)
        for p in sorted((SRC / "client").glob("*.lua"))
        if p.name != "Main.client.lua"
    ]

    replicated = item(
        "ReplicatedStorage", "ReplicatedStorage", "",
        item("Folder", "Shared", "", "".join(shared)) + remotes(),
    )
    server = item(
        "ServerScriptService", "ServerScriptService", "",
        script_node("Script", "Main", SRC / "server" / "Main.server.lua")
        + "".join(server_modules),
    )
    starter_player_scripts = item(
        "StarterPlayerScripts", "StarterPlayerScripts", "",
        script_node("LocalScript", "MainClient", SRC / "client" / "Main.client.lua")
        + "".join(client_modules),
    )
    starter_player = item(
        "StarterPlayer", "StarterPlayer",
        '<float name="CharacterWalkSpeed">17</float>'
        '<float name="CharacterJumpPower">50</float>'
        '<bool name="CharacterUseJumpPower">true</bool>'
        '<float name="CharacterMaxHealth">100</float>',
        starter_player_scripts,
    )
    lighting = item(
        "Lighting", "Lighting",
        '<float name="ClockTime">0</float>'
        '<float name="Brightness">2.2</float>'
        '<float name="FogStart">180</float>'
        '<float name="FogEnd">1700</float>'
        '<bool name="GlobalShadows">true</bool>'
        '<token name="Technology">4</token>',
    )
    spawn_props = (
        '<bool name="Anchored">true</bool>'
        '<bool name="CanCollide">false</bool>'
        '<float name="Transparency">1</float>'
        '<Vector3 name="Size"><X>6</X><Y>1</Y><Z>6</Z></Vector3>'
        '<CoordinateFrame name="CFrame"><X>0</X><Y>1.5</Y><Z>120</Z>'
        '<R00>1</R00><R01>0</R01><R02>0</R02>'
        '<R10>0</R10><R11>1</R11><R12>0</R12>'
        '<R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>'
        '<bool name="Neutral">true</bool>'
        '<bool name="Enabled">true</bool>'
        '<float name="Duration">0</float>'
    )
    workspace = item(
        "Workspace", "Workspace",
        '<bool name="StreamingEnabled">true</bool>'
        '<float name="Gravity">196.2</float>'
        '<float name="FallenPartsDestroyHeight">-500</float>',
        item("SpawnLocation", "NeonViceSpawn", spawn_props),
    )

    services = [
        workspace,
        lighting,
        replicated,
        server,
        starter_player,
        item("StarterGui", "StarterGui"),
        item("StarterPack", "StarterPack"),
        item("ServerStorage", "ServerStorage"),
        item("SoundService", "SoundService"),
        item("Teams", "Teams"),
    ]
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
        "  <External>null</External>\n  <External>nil</External>\n"
        + "\n".join(services)
        + "\n</roblox>\n"
    )
    OUT.write_text(xml, encoding="utf-8")
    print(f"Built {OUT} ({OUT.stat().st_size / 1024:.1f} KB, {REFS} instances)")


if __name__ == "__main__":
    main()
