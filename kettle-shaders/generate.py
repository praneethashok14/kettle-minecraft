"""Writes the small per-dimension files that choose what each program in shaders/program is used for."""
import os, shutil
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "shaders")
LIT, UNLIT = "lit", "unlit"
PROGRAMS = {
    "gbuffers_basic": (UNLIT, ["GAIN 1.0", "FADE", "PLAIN_BLEND"]),  # also lines: with a gbuffers_line of our own, Iris would not give them any width
    "gbuffers_textured": (LIT, ["PARTICLE"]),
    "gbuffers_textured_lit": (LIT, ["PARTICLE"]),
    "gbuffers_terrain": (LIT, ["TERRAIN"]),
    "gbuffers_damagedblock": (UNLIT, ["TEXTURED", "GAIN 1.0"]),
    "gbuffers_block": (LIT, ["ENTITY"]),
    "gbuffers_item": (LIT, ["ENTITY"]),
    "gbuffers_entities": (LIT, ["ENTITY"]),
    "gbuffers_lightning": (UNLIT, ["GAIN 4.0"]),
    "gbuffers_hand": (LIT, ["HAND", "ENTITY"]),
    "gbuffers_water": (LIT, ["TERRAIN", "WATER"]),
    "gbuffers_weather": (LIT, ["PARTICLE", "WEATHER"]),
    "gbuffers_beaconbeam": (UNLIT, ["TEXTURED", "GAIN 2.5", "FADE"]),
    "gbuffers_spidereyes": (UNLIT, ["TEXTURED", "GAIN 2.0", "FADE"]),
    "gbuffers_armor_glint": (UNLIT, ["TEXTURED", "GAIN 1.0", "FADE"]),
    "gbuffers_clouds": (LIT, ["PARTICLE"]),
    "gbuffers_skybasic": ("sky", []),
    "gbuffers_skytextured": (UNLIT, ["TEXTURED", "GAIN 2.2"]),
    "shadow": ("shadow", []),
    "prepare": ("backdrop", []),
    "deferred": ("contact", []),
    "deferred1": ("contact_blend", []),  # in the Overworld this is the aurora, and contact_blend comes after it
    "dh_terrain": (LIT, ["DISTANT"]),
    "dh_water": (LIT, ["DISTANT", "WATER"]),
    "composite": ("composite", []),
    "final": ("final", []),
}
for folder, dimension in (("world0", "OVERWORLD"), ("world-1", "NETHER"), ("world1", "END")):
    out = os.path.join(ROOT, folder)
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    programs = dict(PROGRAMS)
    if dimension == "OVERWORLD":
        programs["deferred1"], programs["deferred2"] = ("aurora", []), PROGRAMS["deferred1"]
    for name, (program, defines) in programs.items():
        if name == "prepare" and dimension == "OVERWORLD":
            continue
        if name in ("shadow", "composite") and dimension != "OVERWORLD":
            continue
        for ext in ("vsh", "fsh"):
            source = program
            if ext == "vsh" and program in ("final", "contact", "contact_blend"):
                source = "screen"
            if name == "gbuffers_skytextured" and dimension == "END":
                defines = ["TEXTURED", "GAIN 1.0", "END_SKYBOX"]
            if name == "gbuffers_skytextured" and dimension == "NETHER":
                defines = ["TEXTURED", "GAIN 2.2", "NETHER_SKYBOX"]
            lines = ["#version 120", f"#define {dimension}"] + [f"#define {d}" for d in defines]
            lines.append(f'#include "/program/{source}.{ext}"')
            with open(os.path.join(out, f"{name}.{ext}"), "w") as f:
                f.write("\n".join(lines) + "\n")
