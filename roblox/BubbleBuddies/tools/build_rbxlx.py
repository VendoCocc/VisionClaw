#!/usr/bin/env python3
"""Build BubbleBuddies.rbxlx from src/ so the game opens directly in Roblox Studio.

Same layout as default.project.json (Rojo):
  src/shared -> ReplicatedStorage.Shared
  src/server -> ServerScriptService.Server
  src/client -> StarterPlayer.StarterPlayerScripts.Client

Usage: python3 tools/build_rbxlx.py
"""
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "BubbleBuddies.rbxlx"

counter = 0


def ref():
    global counter
    counter += 1
    return f"RBX{counter:08X}"


def script_item(path: Path, indent: str) -> str:
    name = path.name
    if name.endswith(".server.lua"):
        cls, name = "Script", name[: -len(".server.lua")]
    elif name.endswith(".client.lua"):
        cls, name = "LocalScript", name[: -len(".client.lua")]
    else:
        cls, name = "ModuleScript", name[: -len(".lua")]
    source = path.read_text(encoding="utf-8")
    if "]]>" in source:
        raise SystemExit(f"{path} contains ']]>' which cannot go in CDATA")
    return (
        f'{indent}<Item class="{cls}" referent="{ref()}">\n'
        f"{indent}  <Properties>\n"
        f'{indent}    <string name="Name">{escape(name)}</string>\n'
        f'{indent}    <ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>\n'
        f"{indent}  </Properties>\n"
        f"{indent}</Item>\n"
    )


def folder_item(name: str, directory: Path, indent: str) -> str:
    out = (
        f'{indent}<Item class="Folder" referent="{ref()}">\n'
        f"{indent}  <Properties>\n"
        f'{indent}    <string name="Name">{escape(name)}</string>\n'
        f"{indent}  </Properties>\n"
    )
    for path in sorted(directory.glob("*.lua")):
        out += script_item(path, indent + "  ")
    return out + f"{indent}</Item>\n"


def service(cls: str, inner: str, props: str = "") -> str:
    return (
        f'  <Item class="{cls}" referent="{ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">{cls}</string>\n'
        f"{props}"
        f"    </Properties>\n"
        f"{inner}"
        f"  </Item>\n"
    )


def main():
    src = ROOT / "src"
    body = ""
    body += service("Workspace", "", '      <bool name="StreamingEnabled">false</bool>\n')
    body += service("ReplicatedStorage", folder_item("Shared", src / "shared", "    "))
    body += service("ServerScriptService", folder_item("Server", src / "server", "    "))
    starter_scripts = (
        f'    <Item class="StarterPlayerScripts" referent="{ref()}">\n'
        f"      <Properties>\n"
        f'        <string name="Name">StarterPlayerScripts</string>\n'
        f"      </Properties>\n"
        + folder_item("Client", src / "client", "      ")
        + "    </Item>\n"
    )
    body += service("StarterPlayer", starter_scripts)
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
        + body
        + "</roblox>\n"
    )
    OUT.write_text(xml, encoding="utf-8")
    print(f"Wrote {OUT.relative_to(ROOT)} ({len(xml) // 1024} KB)")


if __name__ == "__main__":
    main()
