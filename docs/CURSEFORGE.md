# CurseForge publish checklist (Boobuh)

Upload ZIP (ready):

`dist/DarkSoulsLocations-1.1.0.zip`

## Project fields

| Field | Value |
| --- | --- |
| Name | Dark Souls Locations |
| Slug | `dark-souls-locations` (if free) |
| Game | World of Warcraft |
| Category | Interface Enhancements (also Map & Minimap if offered) |
| License | MIT |
| Source | https://github.com/Boobuh/dark-souls-locations-wow |
| Issues | https://github.com/Boobuh/dark-souls-locations-wow/issues |
| Summary | Dark Souls-style zone name reveal and discovery sound for WoW (Forever, Retail, Classic flavors). |
| Game versions on file | Forever / Retail / MoP Classic / Cata Classic / Anniversary / Titan Reforged / Classic Era |
| Release type | Release |
| Display name | Dark Souls Locations 1.1.0 |

## Description (paste)

Dark Souls Locations shows a centered location title when you enter a new zone — serif type, thin expanding rule, discovery sound — inspired by Dark Souls area banners.

Works on **Forever**, **Retail**, **MoP Classic**, **Cataclysm Classic**, **Classic Anniversary**, **Titan Reforged**, and **Classic Era** (one ZIP).

- `/dsl test` preview
- Toggle sound, subzones, and Blizzard zone text
- Font: Cormorant Garamond (SIL OFL)
- Sound: see `Media/Sounds/SOURCES.md` (not FromSoftware audio)

Source: https://github.com/Boobuh/dark-souls-locations-wow

## Steps

1. Log in at https://authors.curseforge.com/ as **Boobuh** (GitHub SSO).
2. Create project → World of Warcraft → fill fields above (or open existing project).
3. Upload `DarkSoulsLocations-1.1.0.zip`, tag all supported game versions, release type **Release**.
4. Wait for moderation. After approval, the listing syncs to the CurseForge app.

## Upload API (after project exists)

1. Create a token: https://authors.curseforge.com/account/api-tokens  
2. Note the numeric project ID from the project URL.
3. Run:

```bash
export CF_API_TOKEN='…'
export CF_PROJECT_ID='…'
bash scripts/curseforge-upload.sh
```
