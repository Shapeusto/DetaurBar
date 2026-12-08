-- DetaurBar_UI_ArmorIcons.lua
-- Shows user-chosen armor-type icons on enemy player nameplates when the
-- "Show armor" setting is enabled. Icon is drawn above EVERY visible enemy
-- player plate. In 3.3.5a enemy player nameplates show a class-colored health
-- bar, so the class (and thus armor type) is read from the bar color without a
-- unitID. The current target and mouseover plates fall back to reliable
-- unit-based class detection.

DetaurBar = DetaurBar or {}
DetaurBar.UI = DetaurBar.UI or {}

local CLASS_ARMOR = {
    WARRIOR = "Plate", PALADIN = "Plate", DEATHKNIGHT = "Plate",
    HUNTER = "Mail", SHAMAN = "Mail",
    ROGUE = "Leather", DRUID = "Leather",
    MAGE = "Cloth", PRIEST = "Cloth", WARLOCK = "Cloth",
}
for k, v in pairs(CLASS_ARMOR) do
    CLASS_ARMOR[k:lower()] = v
end

local SCAN_INTERVAL = 0.2

local plates = {}
local skins = {}
local targetPlate
local mousePlate
local skullPlate
local found = {}
local plateCache = {}

-- Reverse lookup: nameplate healthbar color -> class (LibNameplates technique).
-- Enemy player nameplates show a class-colored bar, so matching the bar color
-- against RAID_CLASS_COLORS identifies the class without a unitID.
local colorToClass = {}
if RAID_CLASS_COLORS then
    for class, c in pairs(RAID_CLASS_COLORS) do
        local key = string.format("%d,%d,%d",
            math.floor((c.r or 0) * 100 + 0.5),
            math.floor((c.g or 0) * 100 + 0.5),
            math.floor((c.b or 0) * 100 + 0.5))
        colorToClass[key] = class
    end
end

local function GetSettingsTable()
    if DetaurBar.Data and DetaurBar.Data.GetSettings then
        return DetaurBar.Data.GetSettings()
    end
    if DetaurBarDB and DetaurBarDB.settings then
        return DetaurBarDB.settings
    end
    return {}
end

local function IsNamePlate(frame)
    if not frame then return false end
    if frame.RealPlate or frame.extended or frame.UnitFrame or frame.aloftData then
        return true
    end
    local _, r2 = frame:GetRegions()
    return r2 and r2:GetObjectType() == "Texture" and r2:GetTexture() == "Interface\\Tooltips\\Nameplate-Border"
end

local function GetNameRegion(frame)
    if not frame then return nil end
    if frame.extended and frame.extended.regions and frame.extended.regions.name then
        return frame.extended.regions.name
    elseif frame.aloftData and frame.aloftData.nameTextRegion then
        return frame.aloftData.nameTextRegion
    elseif frame.oldName then
        return frame.oldName
    elseif frame.oldname then
        return frame.oldname
    end
    return select(7, frame:GetRegions())
end

local function GetHighlightRegion(frame)
    if not frame then return nil end
    if frame.extended and frame.extended.regions then
        return frame.extended.regions.highlight or frame.extended.regions.highlightTexture
    elseif frame.aloftData and frame.aloftData.highlightRegion then
        return frame.aloftData.highlightRegion
    elseif frame.highlight then
        return frame.highlight
    end
    return select(6, frame:GetRegions())
end

local function GetRaidIconRegion(frame)
    if not frame then return nil end
    if frame.extended and frame.extended.regions and frame.extended.regions.raidicon then
        return frame.extended.regions.raidicon
    end
    local n = select("#", frame:GetRegions())
    for i = 1, n do
        local r = select(i, frame:GetRegions())
        if r and r.GetTexture then
            local tex = r:GetTexture()
            if tex and string.find(tex, "RaidTargeting", 1, true) then
                return r
            end
        end
    end
    if n >= 10 then
        local r = select(10, frame:GetRegions())
        if r and r.GetObjectType and r:GetObjectType() == "Texture" and r.GetTexCoord then
            return r
        end
    end
    return nil
end

local function StripRealm(name)
    if not name then return name end
    return name:match("^(.+)%-") or name
end

local function PlateMatchesUnit(plate, unit)
    local region = GetNameRegion(plate)
    if not region or not region.GetText then return false end
    local plateName = StripRealm(region:GetText() or "")
    local unitName = StripRealm(UnitName(unit))
    return plateName == unitName
end

local function GetEnemyArmorType(unit)
    if not UnitExists(unit) then return nil end
    if not UnitIsPlayer(unit) then return nil end
    if UnitIsFriend("player", unit) then return nil end
    local classFile = select(2, UnitClass(unit))
    return classFile and CLASS_ARMOR[classFile] or nil
end

-- Find the N-th direct child of a plate that is a statusbar (health = 1,
-- cast = 2). This ignores our custom skin frame and any non-bar children.
local function FindPlateBar(frame, index, field)
    if frame[field] then return frame[field] end
    local count = 0
    local children = { frame:GetChildren() }
    for i = 1, #children do
        local c = children[i]
        if c and c.SetMinMaxValues then
            count = count + 1
            if count == index then
                frame[field] = c
                return c
            end
        end
    end
    return nil
end

local function GetHealthBar(frame)
    if not frame then return nil end
    if frame.extended and frame.extended.bars and frame.extended.bars.health then
        return frame.extended.bars.health
    elseif frame.aloftData and frame.aloftData.healthBar then
        return frame.aloftData.healthBar
    end
    return FindPlateBar(frame, 1, "detaurHealthBar")
end

local function GetCastBar(frame)
    if not frame then return nil end
    return FindPlateBar(frame, 2, "detaurCastBar")
end

-- Class color -> armor type for an arbitrary nameplate, cached per plate.
local function GetPlateArmorType(plate)
    local cached = plateCache[plate]
    local bar = GetHealthBar(plate)
    if not bar or not bar.GetStatusBarColor then
        if cached and cached.sig then
            plateCache[plate] = nil
        end
        return nil
    end
    local r, g, b = bar:GetStatusBarColor()
    local sig = string.format("%d,%d,%d",
        math.floor((r or 0) * 100 + 0.5),
        math.floor((g or 0) * 100 + 0.5),
        math.floor((b or 0) * 100 + 0.5))
    if cached and cached.sig == sig then
        return cached.armor
    end
    local classFile = colorToClass[sig]
    local armor = classFile and CLASS_ARMOR[classFile] or nil
    plateCache[plate] = { sig = sig, armor = armor }
    return armor
end

local function GetOrCreateIcon(plate)
    local icon = plates[plate]
    if icon then return icon end
    icon = CreateFrame("Frame", nil, plate)
    icon:SetSize(22, 22)
    local tex = icon:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints(icon)
    icon.tex = tex
    icon:SetPoint("BOTTOM", plate, "TOP", 0, 6)
    icon:SetFrameLevel(plate:GetFrameLevel() or 0)
    icon:Hide()
    plates[plate] = icon
    return icon
end

local function UpdateAllPlateIcon(plate, settings)
    local icon = plates[plate]
    local armorType
    if plate == targetPlate then
        armorType = GetEnemyArmorType("target")
    elseif plate == mousePlate then
        armorType = GetEnemyArmorType("mouseover")
    else
        armorType = GetPlateArmorType(plate)
    end
    if not settings.showArmorEnabled or not armorType then
        if icon then icon:Hide() end
        return
    end
    if settings["armorShow" .. armorType] == false then
        if icon then icon:Hide() end
        return
    end
    local iconPath = settings.armorIcons and settings.armorIcons[armorType]
    if not iconPath then
        if icon then icon:Hide() end
        return
    end
    if not icon then
        icon = GetOrCreateIcon(plate)
    end
    if icon.curPath ~= iconPath then
        icon.tex:SetTexture(iconPath)
        icon.curPath = iconPath
    end
    icon:Show()
end

-- TidyPlates-style skin. The client renders the real nameplate position itself
-- (Lua cannot move it), so we cannot scale the Blizzard plate without it drifting.
-- Instead we hide the Blizzard artwork and draw our own health bar, name and
-- castbar in a child frame anchored to the plate CENTRE, then scale that frame
-- with the slider. Scaling around the centre keeps it perfectly in place.
local SKIN_NAME_HEIGHT = 12

local function CaptureOriginals(plate)
    if plate.detaurOrig then return end
    local orig = { regions = {}, alphas = {} }
    local n = select("#", plate:GetRegions())
    for i = 1, n do
        local r = select(i, plate:GetRegions())
        orig.regions[i] = r
        if r and r.GetAlpha then orig.alphas[i] = r:GetAlpha() end
    end
    local hb = GetHealthBar(plate)
    if hb then
        orig.health = hb
        orig.healthAlpha = hb:GetAlpha()
    end
    local cb = GetCastBar(plate)
    if cb then
        orig.cast = cb
        orig.castAlpha = cb:GetAlpha()
    end
    orig.raidicon = GetRaidIconRegion(plate)
    plate.detaurOrig = orig
end

local function SetOriginalAlpha(plate, hide)
    CaptureOriginals(plate)
    local o = plate.detaurOrig
    for i = 1, #o.regions do
        local r = o.regions[i]
        if r and r.SetAlpha then
            r:SetAlpha(hide and 0 or (o.alphas[i] or 1))
        end
    end
    if o.health then o.health:SetAlpha(hide and 0 or (o.healthAlpha or 1)) end
    if o.cast then o.cast:SetAlpha(hide and 0 or (o.castAlpha or 1)) end
end

local function CreateSkin(plate)
    local hb = GetHealthBar(plate)
    local barW = (hb and hb:GetWidth()) or 0
    if barW < 20 then barW = 100 end
    local barH = (hb and hb:GetHeight()) or 0
    if barH < 4 then barH = 10 end

    local skin = CreateFrame("Frame", nil, plate)
    skin:SetPoint("CENTER", plate, "CENTER", 0, 0)
    skin:SetSize(barW, barH + SKIN_NAME_HEIGHT)
    skin:SetFrameLevel((plate:GetFrameLevel() or 0) + 8)

    local hp = CreateFrame("StatusBar", nil, skin)
    hp:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    hp:SetHeight(barH)
    hp:SetPoint("BOTTOMLEFT", skin, "BOTTOMLEFT", 0, 0)
    hp:SetPoint("BOTTOMRIGHT", skin, "BOTTOMRIGHT", 0, 0)
    local hpbg = hp:CreateTexture(nil, "BACKGROUND")
    hpbg:SetAllPoints(hp)
    hpbg:SetTexture(0, 0, 0, 0.8)
    skin.hp = hp

    local border = CreateFrame("Frame", nil, hp)
    border:SetPoint("TOPLEFT", hp, "TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", 1, -1)
    border:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 8,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    border:SetBackdropBorderColor(0.15, 0.15, 0.15, 0.9)
    skin.border = border

    local name = skin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    name:SetPoint("BOTTOM", hp, "TOP", 0, 1)
    name:SetJustifyH("CENTER")
    skin.name = name

    local raid = skin:CreateTexture(nil, "OVERLAY")
    raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    raid:SetSize(20, 20)
    raid:SetPoint("BOTTOM", skin, "TOP", 0, 2)
    raid:Hide()
    skin.raid = raid

    local cast = CreateFrame("StatusBar", nil, skin)
    cast:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    cast:SetHeight(math.max(4, barH * 0.6))
    cast:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", 0, -2)
    cast:SetPoint("TOPRIGHT", hp, "BOTTOMRIGHT", 0, -2)
    local castbg = cast:CreateTexture(nil, "BACKGROUND")
    castbg:SetAllPoints(cast)
    castbg:SetTexture(0, 0, 0, 0.8)
    cast:Hide()
    skin.cast = cast

    skins[plate] = skin
    return skin
end

local function UpdatePlateSkin(plate, settings)
    local scale = settings.nameplateScale or 1.0
    local active = settings.customNameplatesEnabled and true or false

    if active then
        SetOriginalAlpha(plate, true)
        local skin = skins[plate]
        if not skin then skin = CreateSkin(plate) end
        skin:Show()
        skin:SetScale(scale)

        local hb = GetHealthBar(plate)
        if hb and hb.GetValue then
            local mn, mx = hb:GetMinMaxValues()
            skin.hp:SetMinMaxValues(mn or 0, mx or 1)
            skin.hp:SetValue(hb:GetValue() or 0)
            local r, g, b = hb:GetStatusBarColor()
            skin.hp:SetStatusBarColor(r or 1, g or 0, b or 0)
        end

        local nr = GetNameRegion(plate)
        if nr then
            skin.name:SetText(nr:GetText() or "")
            local r, g, b = nr:GetTextColor()
            skin.name:SetTextColor(r or 1, g or 1, b or 1)
        end

        if settings.skullOnTargetEnabled and plate == skullPlate then
            skin.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
            skin.raid:SetTexCoord(0.75, 0.25, 0.75, 0.5, 1.0, 0.25, 1.0, 0.5)
            local skullSize = settings.skullIconSize or 20
            skin.raid:SetSize(skullSize, skullSize)
            skin.raid:Show()
        else
            skin.raid:SetSize(20, 20)
            local orig = plate.detaurOrig
            local raidRegion = orig and orig.raidicon
            if not raidRegion then
                raidRegion = GetRaidIconRegion(plate)
                if raidRegion and orig then orig.raidicon = raidRegion end
            end
            if raidRegion and raidRegion.IsShown and raidRegion:IsShown() and raidRegion.GetTexCoord then
                local tex = raidRegion.GetTexture and raidRegion:GetTexture()
                if tex then skin.raid:SetTexture(tex) end
                skin.raid:SetTexCoord(raidRegion:GetTexCoord())
                skin.raid:Show()
            else
                skin.raid:Hide()
            end
        end

        if plate == targetPlate then
            skin.border:SetBackdropBorderColor(1.0, 0.82, 0.0, 1.0)
        elseif plate == mousePlate then
            skin.border:SetBackdropBorderColor(1.0, 1.0, 1.0, 1.0)
        else
            skin.border:SetBackdropBorderColor(0.15, 0.15, 0.15, 0.9)
        end

        local cb = GetCastBar(plate)
        if cb and cb.IsShown and cb:IsShown() then
            skin.cast:Show()
            local mn, mx = cb:GetMinMaxValues()
            skin.cast:SetMinMaxValues(mn or 0, mx or 1)
            skin.cast:SetValue(cb:GetValue() or 0)
            local r, g, b = cb:GetStatusBarColor()
            skin.cast:SetStatusBarColor(r or 1, g or 0, b or 0)
        else
            skin.cast:Hide()
        end
    else
        if plate.detaurSkinActive then
            SetOriginalAlpha(plate, false)
        end
        local skin = skins[plate]
        if skin then skin:Hide() end
    end

    plate.detaurSkinActive = active
end

local scanFrame = CreateFrame("Frame", nil, WorldFrame)
scanFrame:SetFrameStrata("TOOLTIP")
scanFrame:Show()
scanFrame:SetScript("OnUpdate", function(self, elapsed)
    local settings = GetSettingsTable()

    self.t = (self.t or 0) + (elapsed or 0)
    if self.t >= SCAN_INTERVAL then
        self.t = 0

        wipe(found)
        for i = 1, WorldFrame:GetNumChildren() do
            local child = select(i, WorldFrame:GetChildren())
            if IsNamePlate(child) then
                found[child] = true
            end
        end

        targetPlate = nil
        if UnitExists("target") and UnitIsPlayer("target") and not UnitIsFriend("player", "target") then
            for plate in pairs(found) do
                if plate:IsShown() and plate:GetAlpha() >= 0.99 and PlateMatchesUnit(plate, "target") then
                    targetPlate = plate
                    break
                end
            end
        end

        skullPlate = targetPlate
        if not skullPlate and UnitExists("target") and not UnitIsFriend("player", "target") then
            for plate in pairs(found) do
                if plate:IsShown() and plate:GetAlpha() >= 0.99 and PlateMatchesUnit(plate, "target") then
                    skullPlate = plate
                    break
                end
            end
        end

        mousePlate = nil
        if UnitExists("mouseover") and UnitIsPlayer("mouseover") and not UnitIsFriend("player", "mouseover") then
            for plate in pairs(found) do
                if plate:IsShown() and PlateMatchesUnit(plate, "mouseover") then
                    mousePlate = plate
                    break
                end
            end
        end

        if not settings.showArmorEnabled then
            for plate, icon in pairs(plates) do
                if icon then icon:Hide() end
            end
        else
            for plate, icon in pairs(plates) do
                if not found[plate] and icon then
                    icon:Hide()
                end
            end

            for plate in pairs(found) do
                UpdateAllPlateIcon(plate, settings)
            end
        end
    end

    -- Custom scaled nameplate skin (replaces Blizzard art while scale ~= 1).
    for plate in pairs(found) do
        UpdatePlateSkin(plate, settings)
    end
end)

-- The class is read from the nameplate health bar color, so enemy player
-- nameplates must show class colors. Some clients default this off (bars stay
-- red). Enable it once on login.
local cvFrame = CreateFrame("Frame")
cvFrame:RegisterEvent("PLAYER_LOGIN")
cvFrame:SetScript("OnEvent", function()
    if not GetCVar("ShowClassColorInNameplate") then return end
    if GetCVar("ShowClassColorInNameplate") ~= "1" then
        pcall(SetCVar, "ShowClassColorInNameplate", "1")
        print("DetaurBar: enabled class colors on nameplates (needed for armor icons over all enemies).")
    end
end)

-- Local skull indicator on the current target's custom nameplate.
function DetaurBar.UI.RefreshTargetSkull()
    scanFrame.t = SCAN_INTERVAL
end

local skullFrame = CreateFrame("Frame")
skullFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
skullFrame:SetScript("OnEvent", function()
    DetaurBar.UI.RefreshTargetSkull()
end)

