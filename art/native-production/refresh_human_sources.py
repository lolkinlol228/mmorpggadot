"""Rebuild dependent native human drawings after an authored pose edit.

Runs source renderers in dependency order, rebuilds layered action/body sources,
and refreshes existing exports. Does not touch production assets or tools/.
"""
from pathlib import Path
import json
import subprocess

ROOT = Path(__file__).resolve().parent
PROJECT = ROOT.parent.parent
GODOT = Path(r"C:\Users\isi08\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe")
ASE = Path(r"C:\Users\isi08\Downloads\Aseprite-SteamRIP.com\Aseprite\Aseprite.exe")
LOG = ROOT / "human-slash/refresh.log"


def run(command):
    result = subprocess.run([str(x) for x in command], cwd=PROJECT,
                            capture_output=True, text=True, encoding="utf-8",
                            errors="replace", creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
    output = result.stdout + result.stderr
    assert result.returncode == 0, output
    assert "SCRIPT ERROR" not in output and "ERROR:" not in output, output
    if not output.strip():
        output = "OK: Aseprite batch export completed"
    if output.lstrip().startswith("{"):
        json.loads(output)
        output = "OK: existing Aseprite sheet export refreshed"
    with LOG.open("a", encoding="utf-8") as stream:
        stream.write(output + "\n")
    print(output.strip(), flush=True)


def godot(script, *args):
    run([GODOT, "--headless", "--path", PROJECT, "--script",
         "art/native-production/" + script, "--quit-after", "120", "--",
         "--autotest", *args])


def ase(script, *params):
    run([ASE, "-b", "--noinapp", *params, "--script",
         "art/native-production/" + script])


LOG.write_bytes(b"")
for script, args in [
    ("render_slash.gd", []), ("assemble_master.gd", []),
    ("split_materials.gd", []), ("render_base_tunic.gd", []),
    ("render_clothing.gd", ["--gear=jerkin"]),
    ("render_clothing.gd", ["--gear=robe"]),
    ("render_boots.gd", []), ("render_headwear.gd", []),
    ("render_hairstyles.gd", []), ("render_human_skins.gd", []),
    ("render_face_options.gd", []), ("render_beards.gd", []),
    ("render_elf_heads.gd", [])
]:
    godot(script, *args)

for script in ["assemble_slash.lua", "assemble_master.lua", "assemble_base_tunic.lua"]:
    ase(script)
for gear in ["jerkin", "robe"]:
    ase("assemble_clothing.lua", "--script-param", "gear=" + gear)
for rarity in range(6):
    ase("assemble_boots.lua", "--script-param", "rarity=" + str(rarity))
for tone in ["light", "mid", "dark"]:
    ase("assemble_human_skins.lua", "--script-param", "tone=" + tone)

# Update only exports which already exist, retaining the established naming.
for folder in ["human-slash", "human-master", "human-materials", "human-jerkin",
               "human-robe", "human-boots", "human-skins"]:
    for source in sorted((ROOT / folder).glob("*.aseprite")):
        export = source.with_name(source.stem + "-roundtrip.png")
        if export.exists():
            command = [ASE, "-b", "--noinapp", source, "--sheet", export]
            metadata = export.with_suffix(".json")
            if metadata.exists():
                command += ["--list-tags", "--data", metadata, "--format", "json-array"]
            run(command)
            if metadata.exists():
                metadata.write_bytes((json.dumps(json.loads(metadata.read_text()),
                                                separators=(",", ":")) + "\n").encode())
        if source.stem.endswith("-preview"):
            gif = source.with_name(source.stem.removesuffix("-preview") + ".gif")
            if gif.exists():
                run([ASE, "-b", "--noinapp", source, "--save-as", gif])
print("OK: human source dependency chain refreshed", flush=True)
