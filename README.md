# Dark Souls Locations

A World of Warcraft addon that shows zone names the way Dark Souls announces a new area — centered serif title, thin expanding rule, discovery sound.

**Author:** Boobuh  
**Clients:** Forever, Retail, MoP Classic, Cataclysm Classic, Classic Anniversary, Titan Reforged, Classic Era (one ZIP)

## Install

1. Copy the `DarkSoulsLocations` folder into that flavor’s AddOns directory, for example:

   | Client | Folder |
   | --- | --- |
   | Forever | `World of Warcraft/_forever_/Interface/AddOns/` |
   | Retail | `World of Warcraft/_retail_/Interface/AddOns/` |
   | MoP Classic | `World of Warcraft/_classic_/Interface/AddOns/` |
   | Classic Era | `World of Warcraft/_classic_era_/Interface/AddOns/` |
   | Anniversary | `World of Warcraft/_anniversary_/Interface/AddOns/` |

2. Fully restart the client (fonts and sounds are only discovered at startup).
3. Enable **Dark Souls Locations** on the character select AddOns list.

## Usage

Walk into a new zone (or subzone). The title fades in, the line grows from the center, the discovery cue plays, then everything fades out.

| Command | Action |
| --- | --- |
| `/dsl test` | Preview the reveal with your current zone name |
| `/dsl sound` | Toggle discovery sound |
| `/dsl subzones` | Toggle subzone announcements |
| `/dsl blizzard` | Toggle hiding Blizzard zone text |
| `/dsl on` / `/dsl off` | Enable / disable the addon |
| `/dsl help` | Print commands |

## Look & sound (licensing)

This addon is **inspired by** Dark Souls location banners. It does **not** ship FromSoftware / Bandai Namco fonts or audio.

| Asset | Choice | License |
| --- | --- | --- |
| Title font | [Cormorant Garamond](https://github.com/CatharsisFonts/Cormorant) (Regular / Medium) — elegant Garamond-like serif closer to DS “New Londo Ruins” | SIL Open Font License 1.1 (`Media/Fonts/OFL.txt`) |
| Underline | Soft fade-at-ends rule (`Media/Textures/fade-line`) | Original to this repo |
| Discovery sound | `Media/Sounds/new-area.ogg` | See `Media/Sounds/SOURCES.md` |

The authentic Dark Souls “new area” stinger (e.g. clips like [this YouTube reference](https://www.youtube.com/watch?v=UVg5Mnj02zA)) is **copyrighted**. Soundboard / ripped game files are not free to redistribute. Drop your own licensed `.ogg` over `Media/Sounds/new-area.ogg` if you have rights to use it, then fully restart WoW.

## Layout

```
DarkSoulsLocations/
  DarkSoulsLocations.toc
  DarkSoulsLocations.lua
  Media/
    Fonts/      CormorantGaramond-*.ttf + OFL.txt
    Sounds/     new-area.ogg
    Textures/   fade-line.png / .tga
```

## Status

v1.1.0 — multi-client Interface support in one ZIP.
