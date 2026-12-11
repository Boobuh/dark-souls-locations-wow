# Dark Souls Locations (WoW Forever)

A World of Warcraft: **Forever** addon that shows zone names the way Dark Souls announces a new area — centered serif title, thin expanding rule, discovery sound.

**Author:** Boobuh  
**Client:** WoW Forever (`Interface 16001`)

## Install

1. Copy the `DarkSoulsLocations` folder into:

   `World of Warcraft/_forever_/Interface/AddOns/`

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

v1.0.5 — discovery sound plays fully to the end; at most once per 30s.
