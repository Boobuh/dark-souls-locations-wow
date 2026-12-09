--[[
  Dark Souls Locations — Boobuh
  WoW Forever (Interface 16001)

  Shows a centered location title with an expanding rule and plays a
  discovery sound when the player enters a new zone / subzone.
]]

local ADDON_NAME = ...
local FONT_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Fonts\\Cinzel-Regular.ttf"
local FONT_BOLD_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Fonts\\Cinzel-Bold.ttf"
local SOUND_PATH = "Interface\\AddOns\\DarkSoulsLocations\\Media\\Sounds\\new-area.ogg"

local DEFAULTS = {
  enabled = true,
  playSound = true,
  showSubzones = true,
  hideBlizzard = true,
  fontSize = 42,
  holdSeconds = 3.2,
  fadeIn = 1.1,
  fadeOut = 1.4,
  lineExpand = 1.0,
  soundScale = 0.85,
  yOffset = 40,
}

local db
local lastShownKey
local animToken = 0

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

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------

local root = CreateFrame("Frame", "DarkSoulsLocationsFrame", UIParent)
root:SetFrameStrata("HIGH")
root:SetFrameLevel(100)
root:SetSize(900, 120)
root:SetPoint("CENTER", UIParent, "CENTER", 0, DEFAULTS.yOffset)
root:Hide()
root:SetAlpha(0)

local title = root:CreateFontString(nil, "OVERLAY")
title:SetPoint("CENTER", root, "CENTER", 0, 8)
title:SetJustifyH("CENTER")
title:SetTextColor(0.96, 0.95, 0.92, 1)
title:SetShadowColor(0, 0, 0, 0.85)
title:SetShadowOffset(1, -1)

local line = root:CreateTexture(nil, "ARTWORK")
line:SetColorTexture(0.95, 0.94, 0.90, 0.92)
line:SetHeight(1.5)
line:SetPoint("TOP", title, "BOTTOM", 0, -14)
line:SetWidth(1)

local function ApplyFont()
  local size = (db and db.fontSize) or DEFAULTS.fontSize
  local ok = title:SetFont(FONT_BOLD_PATH, size, "")
  if not ok then
    ok = title:SetFont(FONT_PATH, size, "")
  end
  if not ok then
    title:SetFont(STANDARD_TEXT_FONT, size, "")
  end
end

local function StopAnimation()
  animToken = animToken + 1
  root:SetScript("OnUpdate", nil)
  root:Hide()
  root:SetAlpha(0)
  line:SetWidth(1)
end

local function PlayDiscoverySound()
  if not db or not db.playSound then
    return
  end
  local ok = PlaySoundFile(SOUND_PATH, "Master")
  if not ok and PlaySoundFile then
    PlaySoundFile(SOUND_PATH)
  end
end

local function AnimateReveal(text)
  StopAnimation()
  ApplyFont()
  title:SetText(text)

  local fadeIn = db.fadeIn or DEFAULTS.fadeIn
  local hold = db.holdSeconds or DEFAULTS.holdSeconds
  local fadeOut = db.fadeOut or DEFAULTS.fadeOut
  local expand = db.lineExpand or DEFAULTS.lineExpand
  local targetWidth = Clamp(title:GetStringWidth() * 1.55, 220, 780)

  root:ClearAllPoints()
  root:SetPoint("CENTER", UIParent, "CENTER", 0, db.yOffset or DEFAULTS.yOffset)
  root:Show()
  root:SetAlpha(0)
  line:SetWidth(1)

  PlayDiscoverySound()

  local token = animToken
  local t0 = GetTime()

  root:SetScript("OnUpdate", function()
    if token ~= animToken then
      return
    end

    local elapsed = GetTime() - t0

    -- Expanding rule (center-out feel via width growth)
    local expandT = Clamp(elapsed / expand, 0, 1)
    -- ease-out cubic
    local e = 1 - (1 - expandT) ^ 3
    line:SetWidth(1 + (targetWidth - 1) * e)

    if elapsed < fadeIn then
      local a = elapsed / fadeIn
      -- ease-in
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
    -- Best-effort restore; full restore needs /reload after toggling off.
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
    -- Fresh world entry: allow the same zone to show again after a reload/login.
    lastShownKey = nil
    After(0.6, function()
      MaybeShow(false)
    end)
    return
  end

  -- Zone transitions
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
    AnimateReveal((zone ~= "" and zone) or "Firelink Shrine")
    return
  end

  if msg == "sound" then
    db.playSound = not db.playSound
    print("|cffffd100Dark Souls Locations|r sound:", db.playSound and "ON" or "OFF")
    if db.playSound then
      PlayDiscoverySound()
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
