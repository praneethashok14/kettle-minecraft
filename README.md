# Kettle Minecraft

Shaders, a sky and a cleaner interface for Minecraft Java, light enough for a laptop that could boil your tea. Made and tested on Minecraft 26.4.1 with Fabric.

**Downloads:**

- [Kettle Shaders 1.1.1](../../releases/tag/kettle-shaders-1.1.1)
- [Kettle Skies 1.1](../../releases/tag/kettle-skies-1.1)
- [Kettle Shaders (mod), OneInventory and OneBar 1.0](../../releases/tag/v1.0)

| Project | What it does | Needs | Goes in |
|---|---|---|---|
| [Kettle Shaders](kettle-shaders) | Realistic but lightweight shader pack: water reflections, soft light and haze, northern lights, a black hole in the End, Distant Horizons support | Iris 1.12.5 | `shaderpacks` |
| [Kettle Shaders (mod)](kettle-shaders-mod) | Makes Iris shader packs lighter by re-using the shadow map for a few frames | Fabric, Iris 1.12.x (1.12.5 or later), Sodium | `mods` |
| [Kettle Skies](kettle-skies) | Soft, realistic skies with a Milky Way that never sets, northern lights and blinking stars | Skyboxify | `resourcepacks` |
| [OneInventory](oneinventory) | OneClient-style inventory, container screens and tooltips | nothing | `resourcepacks` |
| [OneBar](onebar) | OneClient-style hotbar that matches OneInventory | nothing | `resourcepacks` |

The mod and the shader pack work on their own, but they are made to go together.

## Kettle Shaders
![Far land by day and the northern lights at night](kettle-shaders/preview.jpg)

## Kettle Skies
![Northern lights and the Milky Way](kettle-skies/preview.jpg)

## OneInventory
![Chest, inventory, creative and trading screens](oneinventory/preview.jpg)

## OneBar
![The hotbar](onebar/preview.png)

## Good to know

- In Kettle Skies, set Skyboxify's `filteringMode` to linear if the sky looks pixelated.
- OneBar changes the same textures as other hotbar packs. The pack that is higher in the list wins.
- OneInventory's rounded titles show with the game in English (US). Other languages keep the normal font.

## Building

Each folder holds its own source and build script. OneInventory and OneBar read two shaders and the item names from your own Minecraft 26.4.1 client jar.

## Licence

All five projects are under the [MIT licence](LICENSE), except for these parts made by others:

- OneInventory contains the Poppins font, under the [SIL Open Font License](oneinventory/OFL.txt).
- The OneInventory and OneBar downloads include modified versions of Minecraft's own interface shaders. The original code in those belongs to Mojang.

Not an official Minecraft product. Not approved by or associated with Mojang, Microsoft or Polyfrost.
