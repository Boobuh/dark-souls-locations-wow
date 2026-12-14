--[[
  Dark Souls Locations — Boobuh
  Multi-client: Forever, Retail, MoP/Cata Classic, Anniversary, Titan Reforged, Classic Era

  Shows a centered location title with an expanding rule and plays a
  discovery sound when the player enters a new zone / subzone.

  Visual target: Dark Souls "New Londo Ruins" banner — elegant Garamond-like
  serif, title case, thin rule that fades at both ends.
]]

local ADDON_NAME = ...
local FONT_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Fonts\\CormorantGaramond-Regular.ttf"
local FONT_MEDIUM_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Fonts\\CormorantGaramond-Medium.ttf"
local FONT_SEMIBOLD_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Fonts\\CormorantGaramond-SemiBold.ttf"
local SOUND_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Sounds\\new-area.ogg"
local LINE_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Textures\\fade-line"

local DEFAULTS = {
  enabled = true,
  playSound = true,
  showSubzones = true,
  hideBlizzard = true,
  fontSize = 48,
  holdSeconds = 3.5,
  fadeIn = 1.1,
  fadeOut = 1.4,
  lineExpand = 1.15,
  soundScale = 0.85,
  -- Sit above the player model / name + guild plate (screen center is mid-character).
  yOffset = 170,
}

local SOUND_COOLDOWN = 30
-- Must cover the full new-area.ogg length (incl. end pad). Never interrupt before this.
local SOUND_DURATION = 5.8

local db
local lastShownKey
local animToken = 0
local lastSoundAt = -SOUND_COOLDOWN
local soundEndsAt = 0
local soundHandle

local function After(delay, fn)
  if C_Timer and C_Timer.After then
    C_Timer.After(delay, fn)
    return
  end
  local f = CreateFrame("Frame")
  local ends = GetTime() + delay
  f:SetScript("OnUpdate", function(self)
    if GetTime() >= ends then
      self:SetScript("OnUpdate", nil)
      fn()
    end
  end)
end

local function CopyDefaults(src, dst)
  dst = dst or {}
  for k, v in pairs(src) do
    if type(v) == "table" then
      dst[k] = CopyDefaults(v, dst[k])
    elseif dst[k] == nil then
      dst[k] = v
    end
  end
  return dst
end

local function Clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

-- New Londo Ruins style: Title Case (not ALL CAPS / not Cinzel stone display).
local function FormatLocationName(s)
  if not s or s == "" then
    return s
  end
  local letters = 0
  local upper = 0
  for i = 1, #s do
    local b = s:byte(i)
    if (b >= 65 and b <= 90) or (b >= 97 and b <= 122) then
      letters = letters + 1
      if b >= 65 and b <= 90 then
        upper = upper + 1
      end
    end
  end
  -- Only rewrite when the game/API handed us shouting caps.
  if letters > 0 and upper / letters >= 0.85 then
    local lower = s:lower()
    return (lower:gsub("(%a)([%w']*)", function(a, rest)
      return a:upper() .. rest
    end))
  end
  return s
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------

local root = CreateFrame("Frame", "DarkSoulsLocationsFrame", UIParent)
root:SetFrameStrata("HIGH")
root:SetFrameLevel(100)
root:SetSize(1100, 140)
root:SetPoint("CENTER", UIParent, "CENTER", 0, DEFAULTS.yOffset)
root:Hide()
root:SetAlpha(0)

-- Soft glow layer behind the title (DS white bloom).
local glow = root:CreateFontString(nil, "ARTWORK")
glow:SetPoint("CENTER", root, "CENTER", 0, 10)
glow:SetJustifyH("CENTER")
glow:SetTextColor(1, 1, 1, 0.22)
glow:SetShadowColor(0, 0, 0, 0)
glow:SetShadowOffset(0, 0)

local title = root:CreateFontString(nil, "OVERLAY")
title:SetPoint("CENTER", root, "CENTER", 0, 10)
title:SetJustifyH("CENTER")
title:SetTextColor(0.98, 0.97, 0.94, 0.96)
title:SetShadowColor(0, 0, 0, 0.55)
title:SetShadowOffset(1, -1)

local line = root:CreateTexture(nil, "ARTWORK")
line:SetTexture(LINE_PATH)
line:SetHeight(2)
line:SetWidth(1)
line:SetVertexColor(1, 1, 1, 0.95)
if line.SetBlendMode then
  line:SetBlendMode("ADD")
end

-- FontString BOTTOM includes descent padding; pull the rule up so the visual
-- gap under the glyphs is only ~1–2px (New Londo).
local function LayoutLine()
  local size = (db and db.fontSize) or DEFAULTS.fontSize
  local pull = math.floor(size * 0.30) - 2
  if pull < 2 then
    pull = 2
  end
  line:ClearAllPoints()
  line:SetPoint("TOP", title, "BOTTOM", 0, pull)
end

local function ApplyFont()
  local size = (db and db.fontSize) or DEFAULTS.fontSize
  local glowSize = size + 2
  local function try(fs, path, sz)
    return fs:SetFont(path, sz, "")
  end
  local ok = try(title, FONT_MEDIUM_PATH, size)
    or try(title, FONT_PATH, size)
    or try(title, FONT_SEMIBOLD_PATH, size)
  if not ok then
    title:SetFont(STANDARD_TEXT_FONT, size, "")
  end
  ok = try(glow, FONT_MEDIUM_PATH, glowSize)
    or try(glow, FONT_PATH, glowSize)
    or try(glow, FONT_SEMIBOLD_PATH, glowSize)
  if not ok then
    glow:SetFont(STANDARD_TEXT_FONT, glowSize, "")
  end
  LayoutLine()
end

local function StopAnimation()
  animToken = animToken + 1
  root:SetScript("OnUpdate", nil)
  root:Hide()
  root:SetAlpha(0)
  line:SetWidth(1)
end

-- force=true bypasses the 30s cooldown (slash preview only).
-- Never StopSound mid-cue: Forever was cutting the ~5s file short when interrupted.
local function PlayDiscoverySound(force)
  if not db or not db.playSound then
    return
  end
  local now = GetTime()

  -- Let the current discovery cue finish completely.
  if now < soundEndsAt then
    return
  end

  if not force and (now - lastSoundAt) < SOUND_COOLDOWN then
    return
  end

  soundHandle = nil

  -- Prefer Dialog / Master so SFX ducking is less likely to mute the tail.
  local willPlay, handle
  if PlaySoundFile then
    willPlay, handle = PlaySoundFile(SOUND_PATH, "Dialog")
    if willPlay == false or willPlay == nil then
      willPlay, handle = PlaySoundFile(SOUND_PATH, "Master")
    end
    if willPlay == false or willPlay == nil then
      willPlay, handle = PlaySoundFile(SOUND_PATH)
    end
  end
  -- Older clients may return only a boolean/handle as the first value.
  if type(willPlay) == "number" and not handle then
    handle = willPlay
  end
  soundHandle = handle
  lastSoundAt = now
  soundEndsAt = now + SOUND_DURATION
end

local function AnimateReveal(text, forceSound)
  StopAnimation()
  ApplyFont()
  text = FormatLocationName(text)
  title:SetText(text)
  glow:SetText(text)
  LayoutLine()

  local fadeIn = db.fadeIn or DEFAULTS.fadeIn
  local hold = db.holdSeconds or DEFAULTS.holdSeconds
  local fadeOut = db.fadeOut or DEFAULTS.fadeOut
  local expand = db.lineExpand or DEFAULTS.lineExpand
  -- Rule stretches past the glyph width and fades at the ends via texture alpha.
  local targetWidth = Clamp(title:GetStringWidth() * 2.35, 320, 980)

  root:ClearAllPoints()
  root:SetPoint("CENTER", UIParent, "CENTER", 0, db.yOffset or DEFAULTS.yOffset)
  root:Show()
  root:SetAlpha(0)
  line:SetWidth(1)

  PlayDiscoverySound(forceSound)

  local token = animToken
  local t0 = GetTime()

  root:SetScript("OnUpdate", function()
    if token ~= animToken then
      return
    end

    local elapsed = GetTime() - t0

    local expandT = Clamp(elapsed / expand, 0, 1)
    local e = 1 - (1 - expandT) ^ 3
    line:SetWidth(1 + (targetWidth - 1) * e)

    if elapsed < fadeIn then
      local a = elapsed / fadeIn
      root:SetAlpha(a * a)
      return
    end

    if elapsed < fadeIn + hold then
      root:SetAlpha(1)
      return
    end

    local outElapsed = elapsed - fadeIn - hold
    if outElapsed < fadeOut then
      local a = 1 - (outElapsed / fadeOut)
      root:SetAlpha(a * a)
      return
    end

    StopAnimation()
  end)
end

---------------------------------------------------------------------------
-- Blizzard zone text
---------------------------------------------------------------------------

local function SetBlizzardZoneTextHidden(hidden)
  if not ZoneTextFrame then
    return
  end
  if hidden then
    ZoneTextFrame:UnregisterAllEvents()
    ZoneTextFrame:Hide()
    if SubZoneTextFrame then
      SubZoneTextFrame:UnregisterAllEvents()
      SubZoneTextFrame:Hide()
    end
  else
    ZoneTextFrame:RegisterEvent("ZONE_CHANGED")
    ZoneTextFrame:RegisterEvent("ZONE_CHANGED_INDOORS")
    ZoneTextFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
  end
end

---------------------------------------------------------------------------
-- Location detection
---------------------------------------------------------------------------

local function CurrentLocation()
  local zone = GetZoneText and GetZoneText() or ""
  local sub = GetSubZoneText and GetSubZoneText() or ""
  zone = zone or ""
  sub = sub or ""
  return zone, sub
end

local function LocationKey(zone, sub)
  if db and db.showSubzones and sub ~= "" then
    return zone .. "\0" .. sub, sub
  end
  return zone, zone
end

local function MaybeShow(force)
  if not db or not db.enabled then
    return
  end

  local zone, sub = CurrentLocation()
  if zone == "" then
    return
  end

  local key, display = LocationKey(zone, sub)
  if display == "" then
    display = zone
  end

  if not force and key == lastShownKey then
    return
  end

  lastShownKey = key
  AnimateReveal(display)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("ZONE_CHANGED")
events:RegisterEvent("ZONE_CHANGED_INDOORS")

events:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON_NAME then
      return
    end
    DarkSoulsLocationsDB = CopyDefaults(DEFAULTS, DarkSoulsLocationsDB)
    if DarkSoulsLocationsDB.yOffset == 40 then
      DarkSoulsLocationsDB.yOffset = DEFAULTS.yOffset
    end
    -- Migrate old Cinzel-era font size toward New Londo scale.
    if DarkSoulsLocationsDB.fontSize == 42 then
      DarkSoulsLocationsDB.fontSize = DEFAULTS.fontSize
    end
    db = DarkSoulsLocationsDB
    ApplyFont()
    return
  end

  if event == "PLAYER_LOGIN" then
    if db and db.hideBlizzard then
      SetBlizzardZoneTextHidden(true)
    end
    return
  end

  if event == "PLAYER_ENTERING_WORLD" then
    lastShownKey = nil
    After(0.6, function()
      MaybeShow(false)
    end)
    return
  end

  After(0.15, function()
    MaybeShow(false)
  end)
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

SLASH_DARKSOULSLOCATIONS1 = "/dsl"
SLASH_DARKSOULSLOCATIONS2 = "/darksoulslocations"

SlashCmdList.DARKSOULSLOCATIONS = function(msg)
  msg = (msg or ""):lower():match("^%s*(.-)%s*$")

  if msg == "" or msg == "help" then
    print("|cffffd100Dark Souls Locations|r — /dsl test | sound | subzones | blizzard | on | off")
    return
  end

  if msg == "test" then
    local zone = select(1, CurrentLocation())
    AnimateReveal((zone ~= "" and zone) or "New Londo Ruins", true)
    return
  end

  if msg == "sound" then
    db.playSound = not db.playSound
    print("|cffffd100Dark Souls Locations|r sound:", db.playSound and "ON" or "OFF")
    if db.playSound then
      PlayDiscoverySound(true)
    end
    return
  end

  if msg == "subzones" then
    db.showSubzones = not db.showSubzones
    lastShownKey = nil
    print("|cffffd100Dark Souls Locations|r subzones:", db.showSubzones and "ON" or "OFF")
    return
  end

  if msg == "blizzard" then
    db.hideBlizzard = not db.hideBlizzard
    SetBlizzardZoneTextHidden(db.hideBlizzard)
    print("|cffffd100Dark Souls Locations|r hide Blizzard zone text:", db.hideBlizzard and "ON" or "OFF")
    if not db.hideBlizzard then
      print("  Tip: /reload to fully restore Blizzard zone text events.")
    end
    return
  end

  if msg == "on" then
    db.enabled = true
    print("|cffffd100Dark Souls Locations|r enabled")
    return
  end

  if msg == "off" then
    db.enabled = false
    StopAnimation()
    print("|cffffd100Dark Souls Locations|r disabled")
    return
  end

  print("|cffffd100Dark Souls Locations|r unknown command. Try /dsl help")
end
