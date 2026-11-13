DetaurBar.UI.peopleSubTabs = {}
DetaurBar.UI.peopleSubTabNames = { "Guild", "Enemies" }
DetaurBar.UI.activePeopleSubTab = "Guild"

local function SetPeopleSubTabStyle(subTab)
    if subTab.tabName == DetaurBar.UI.activePeopleSubTab then
        subTab:SetBackdropColor(0.18, 0.12, 0.02, 0.95)
        subTab:SetBackdropBorderColor(1.0, 0.82, 0.0, 1.0)
        subTab.label:SetTextColor(1.0, 0.82, 0.0, 1.0)
    else
        subTab:SetBackdropColor(0, 0, 0, 0.55)
        subTab:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.9)
        subTab.label:SetTextColor(1.0, 1.0, 1.0, 1.0)
    end
end

for i, name in ipairs(DetaurBar.UI.peopleSubTabNames) do
    local subTab = CreateFrame("Button", "DetaurBarPeopleSubTab_" .. name, DetaurBar.UI.frame)
    subTab:SetHeight(24)
    subTab:SetFrameLevel(DetaurBar.UI.frame:GetFrameLevel() + 6)
    subTab:EnableMouse(true)
    subTab.tabName = name
    subTab:Hide()

    subTab:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 12,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    subTab:SetBackdropColor(0, 0, 0, 0.55)
    subTab:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.9)

    local label = subTab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER", subTab, "CENTER", 0, 0)
    label:SetText(name)
    subTab.label = label

    local highlight = subTab:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(subTab)
    highlight:SetTexture(1.0, 0.82, 0.0, 0.12)

    subTab:SetScript("OnClick", function()
        DetaurBar.UI.SelectPeopleSubTab(name)
    end)

    DetaurBar.UI.peopleSubTabs[i] = subTab
end

function DetaurBar.UI.LayoutPeopleSubTabs()
    local totalWidth = DetaurBar.UI.frame:GetWidth() - 28
    local gap = 1
    local n = #DetaurBar.UI.peopleSubTabs
    if n == 0 then return end
    local width = (totalWidth - gap * (n - 1)) / n
    for i, subTab in ipairs(DetaurBar.UI.peopleSubTabs) do
        subTab:SetWidth(width)
        subTab:ClearAllPoints()
        if i == 1 then
            subTab:SetPoint("TOPLEFT", DetaurBar.UI.frame, "TOPLEFT", 14, -60)
        else
            subTab:SetPoint("LEFT", DetaurBar.UI.peopleSubTabs[i-1], "RIGHT", gap, 0)
        end
    end
end

function DetaurBar.UI.UpdatePeopleSubTabVisuals()
    for _, subTab in ipairs(DetaurBar.UI.peopleSubTabs) do
        SetPeopleSubTabStyle(subTab)
        if subTab.tabName == DetaurBar.UI.activePeopleSubTab then
            subTab:Disable()
        else
            subTab:Enable()
        end
    end
end

local lastGuildRosterRequest = 0

function DetaurBar.UI.RequestGuildRoster(force)
    if not IsInGuild() then return end
    local now = GetTime()
    if not force and (now - lastGuildRosterRequest) < 5 then
        return
    end
    lastGuildRosterRequest = now
    GuildRoster()
end

function DetaurBar.UI.SelectPeopleSubTab(subTabName)
    if subTabName ~= "Guild" and subTabName ~= "Enemies" then
        subTabName = "Guild"
    end
    DetaurBar.UI.activePeopleSubTab = subTabName
    DetaurBar.UI.UpdatePeopleSubTabVisuals()

    local isEnemies = subTabName == "Enemies"
    if DetaurBar.UI.editBox then
        if isEnemies then
            DetaurBar.UI.editBox:Show()
        else
            DetaurBar.UI.editBox:ClearFocus()
            DetaurBar.UI.editBox:Hide()
        end
    end
    if DetaurBar.UI.addButton then
        if isEnemies then
            DetaurBar.UI.addButton:Show()
        else
            DetaurBar.UI.addButton:Hide()
        end
    end

    if not isEnemies then
        DetaurBar.UI.RequestGuildRoster()
    end

    DetaurBar.UI.UpdateInputPlaceholder()
    DetaurBar.UI.UpdateContentAnchors()
    DetaurBar.UI.RefreshTasks()
end

StaticPopupDialogs["DETAURBAR_DELETE_ENEMY"] = {
    text = "Remove %s from the Enemies list?",
    button1 = "Yes",
    button2 = "No",
    OnAccept = function()
        local enemyId = DetaurBar.UI.pendingDeleteEnemyId
        DetaurBar.UI.pendingDeleteEnemyId = nil
        if enemyId and DetaurBar.Data.DeleteItem("people_enemies", enemyId) then
            DetaurBar.UI.RefreshTasks()
        end
    end,
    OnCancel = function()
        DetaurBar.UI.pendingDeleteEnemyId = nil
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function SaveEnemyNoteDialog(dialog)
    local data = dialog.enemyId and DetaurBar.Data.GetItemById("people_enemies", dialog.enemyId)
    if data then
        local note = dialog.editBox:GetText() or ""
        note = note:gsub("^%s*(.-)%s*$", "%1")
        data.note = note ~= "" and note or nil
    end
    dialog:Hide()
    DetaurBar.UI.RefreshTasks()
end

function DetaurBar.UI.ShowEnemyNoteDialog(enemyId)
    local data = DetaurBar.Data.GetItemById("people_enemies", enemyId)
    if not data then return end

    local dialog = DetaurBar.UI.enemyNoteDialog
    if not dialog then
        dialog = CreateFrame("Frame", "DetaurBarEnemyNoteDialog", UIParent)
        dialog:SetSize(340, 128)
        dialog:SetPoint("CENTER")
        dialog:SetFrameStrata("DIALOG")
        dialog:SetMovable(true)
        dialog:EnableMouse(true)
        dialog:RegisterForDrag("LeftButton")
        dialog:SetScript("OnDragStart", function(self) self:StartMoving() end)
        dialog:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        dialog:SetBackdrop({
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 12,
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        dialog:SetBackdropColor(0.1, 0.08, 0.06, 0.98)
        dialog:SetBackdropBorderColor(1.0, 0.82, 0.0, 0.9)
        dialog:Hide()

        local title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", dialog, "TOPLEFT", 14, -12)
        title:SetTextColor(1.0, 0.82, 0.0, 1.0)
        dialog.title = title

        local edit = CreateFrame("EditBox", nil, dialog)
        edit:SetSize(312, 24)
        edit:SetPoint("TOPLEFT", dialog, "TOPLEFT", 14, -38)
        edit:SetAutoFocus(false)
        edit:SetTextInsets(5, 5, 0, 0)
        edit:SetFontObject("GameFontHighlight")
        edit:SetMaxLetters(120)
        edit:SetBackdrop({
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 12,
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        edit:SetBackdropColor(0, 0, 0, 0.8)
        edit:SetBackdropBorderColor(0.4, 0.4, 0.4, 1.0)
        edit:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            SaveEnemyNoteDialog(dialog)
        end)
        edit:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
            dialog:Hide()
        end)
        dialog.editBox = edit

        local saveBtn = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
        saveBtn:SetSize(72, 22)
        saveBtn:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -14, 12)
        saveBtn:SetText("Save")
        saveBtn:SetScript("OnClick", function()
            SaveEnemyNoteDialog(dialog)
        end)

        local cancelBtn = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
        cancelBtn:SetSize(72, 22)
        cancelBtn:SetPoint("RIGHT", saveBtn, "LEFT", -6, 0)
        cancelBtn:SetText("Cancel")
        cancelBtn:SetScript("OnClick", function()
            dialog:Hide()
        end)

        dialog:SetScript("OnShow", function(self)
            self.editBox:SetFocus()
        end)
        dialog:SetScript("OnHide", function(self)
            self.editBox:ClearFocus()
        end)

        tinsert(UISpecialFrames, "DetaurBarEnemyNoteDialog")
        DetaurBar.UI.enemyNoteDialog = dialog
    end

    dialog.enemyId = enemyId
    dialog.title:SetText("Note: " .. (data.title or "?"))
    dialog.editBox:SetText(data.note or "")
    dialog:Show()
end

local peopleEvents = CreateFrame("Frame")
peopleEvents:RegisterEvent("PLAYER_LOGIN")
peopleEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
peopleEvents:RegisterEvent("PLAYER_GUILD_UPDATE")
peopleEvents:RegisterEvent("GUILD_ROSTER_UPDATE")
peopleEvents:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_GUILD_UPDATE" then
        DetaurBar.UI.RequestGuildRoster(true)
        return
    end

    if event == "GUILD_ROSTER_UPDATE" then
        DetaurBar.Data.GetGuildMembers()
        local activeTab = DetaurBar.UI.GetState()
        if activeTab == "People" and DetaurBar.UI.activePeopleSubTab == "Guild" then
            DetaurBar.UI.RefreshTasks()
        end
    end
end)
