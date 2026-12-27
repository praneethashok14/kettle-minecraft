#!/usr/bin/env python3
"""build.py <26.4.1 client.jar> : builds OneInventory-1.0.zip (needs Pillow and fontTools)."""
import sharp
import json, os, shutil, subprocess, sys, zipfile
from fontTools import subset
from fontTools.ttLib import TTFont
os.chdir(os.path.dirname(os.path.abspath(__file__)))
jar = zipfile.ZipFile(sys.argv[1]); shutil.rmtree('pack', ignore_errors=True)
MC = 'pack/assets/minecraft/'
def put(p, data):
    os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'w', encoding='utf-8').write(data if isinstance(data, str) else json.dumps(data, indent=1))
subprocess.run([sys.executable, 'generate.py', 'layout.json', MC + 'textures/gui'], check=True)
put('pack/pack.mcmeta', {'pack': {'description': 'OneClient-style inventory and container screens (v1.0)', 'min_format': 104, 'max_format': 104}, 'immediatelyfast': sharp.IFAST})

# Label colours are fixed in the game's code, so the text shader swaps them. World text (signs, name tags) is left alone.
for p, src in sharp.gui(jar).items(): put('pack/' + p, src)
txt = sharp.text(jar); v = txt[sharp.DIR + 'text.vsh']; put(MC + 'shaders/core/text.fsh', txt[sharp.DIR + 'text.fsh'])
assert v.count('    vertexColor = Color;\n') == 1
v = v.replace('    vertexColor = Color;\n', '''    vertexColor = Color;
    ivec3 rgb = ivec3(round(Color.rgb * 255.0));
    if (rgb == ivec3(64)) vertexColor.rgb = vec3(213.0, 219.0, 255.0) / 255.0;                // container titles
    else if (rgb == ivec3(104, 94, 74)) vertexColor.rgb = vec3(169.0, 177.0, 214.0) / 255.0;  // enchanting runes
    else if (rgb == ivec3(52, 47, 37)) vertexColor.rgb = vec3(74.0, 80.0, 92.0) / 255.0;      // locked runes
''')
put(MC + 'shaders/core/text.vsh', v)

# Poppins sits on private characters, and the English titles are spelled with them.
OFF = 0xF0000
f = TTFont('Poppins-SemiBold.ttf'); o = subset.Options(); o.layout_features = []; o.name_IDs = ['*']
s = subset.Subsetter(o); s.populate(unicodes=range(0x21, 0x7F)); s.subset(f)
from fontTools.ttLib.tables._c_m_a_p import CmapSubtable
t = CmapSubtable.newSubtable(12); t.platformID, t.platEncID, t.language, t.format, t.reserved, t.length, t.nGroups = 3, 10, 0, 12, 0, 0, 0
t.cmap = {OFF + k: g for k, g in f.getBestCmap().items()}; f['cmap'].tables = [t]
os.makedirs('pack/assets/oneinventory/font', exist_ok=True); f.save('pack/assets/oneinventory/font/poppins_titles.ttf')
shutil.copy('OFL.txt', 'pack/assets/oneinventory/font/poppins-ofl-license.txt')
put(MC + 'font/default.json', {'providers': [{'type': 'ttf', 'file': 'oneinventory:poppins_titles.ttf', 'size': 9.0, 'oversample': 8.0, 'shift': [0.0, 0.5]}]})
KEYS = ['container.' + k for k in ('barrel blast_furnace brewing cartography_table chest chestDouble crafter crafting dispenser dropper enchant enderchest '
        'furnace grindstone_title hopper inventory loom repair shulkerBox smoker stonecutter upgrade').split()] + ['merchant.trades']
en = json.loads(jar.read('assets/minecraft/lang/en_us.json'))
KEYS += [k for k in en if k.startswith('itemGroup.')]
put(MC + 'lang/en_us.json', {k: ''.join(ch if ch == ' ' else chr(OFF + ord(ch)) for ch in en[k]) for k in KEYS})

out = 'OneInventory-1.0.zip'
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for d, _, fs in sorted(os.walk('pack')):
        for n in sorted(fs): z.write(os.path.join(d, n), os.path.relpath(os.path.join(d, n), 'pack'))
print(out, os.path.getsize(out))
