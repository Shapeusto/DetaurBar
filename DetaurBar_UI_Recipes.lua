-- DetaurBar_UI_Recipes.lua
-- Price > Recipes sub-tab: recipe linking, reagent capture, expand/collapse list

DetaurBar.UI.expandedRecipeId = nil

-- ============================================
--  RECIPES SUB-TAB: panel (link input)
-- ============================================
DetaurBar.UI.recipesPanel = CreateFrame("Frame", nil, DetaurBar.UI.frame)
DetaurBar.UI.recipesPanel:SetPoint("TOPLEFT", DetaurBar.UI.frame, "TOPLEFT", 14, -86)
DetaurBar.UI.recipesPanel:SetPoint("TOPRIGHT", DetaurBar.UI.frame, "TOPRIGHT", -14, -86)
DetaurBar.UI.recipesPanel:SetHeight(32)
DetaurBar.UI.recipesPanel:SetBackdrop({
    bgFile   = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 12, edgeSize = 12,
    insets = { left=3, right=3, top=3, bottom=3 }
})
DetaurBar.UI.recipesPanel:SetBackdropColor(0.1, 0.1, 0.1, 0.95)
DetaurBar.UI.recipesPanel:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
DetaurBar.UI.recipesPanel:Hide()

-- Recipe link input box
DetaurBar.UI.recipesLinkBox = CreateFrame("EditBox", nil, DetaurBar.UI.recipesPanel)
DetaurBar.UI.recipesLinkBox:SetSize(200, 20)
DetaurBar.UI.recipesLinkBox:SetPoint("LEFT", DetaurBar.UI.recipesPanel, "LEFT", 10, 0)
DetaurBar.UI.recipesLinkBox:SetPoint("RIGHT", DetaurBar.UI.recipesPanel, "RIGHT", -10, 0)
DetaurBar.UI.recipesLinkBox:SetTextInsets(4, 4, 0, 0)
DetaurBar.UI.recipesLinkBox:SetAutoFocus(false)
DetaurBar.UI.recipesLinkBox:SetFontObject("GameFontHighlightSmall")
DetaurBar.UI.recipesLinkBox:SetBackdrop({
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 12, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
})
DetaurBar.UI.recipesLinkBox:SetBackdropColor(0, 0, 0, 0.8)
DetaurBar.UI.recipesLinkBox:SetBackdropBorderColor(0.4, 0.4, 0.4, 1.0)
DetaurBar.UI.recipesLinkBox:SetScript("OnEscapePressed", function()
    DetaurBar.UI.recipesLinkBox:SetText("")
    DetaurBar.UI.recipesLinkBox:ClearFocus()
end)
DetaurBar.UI.recipesLinkBox:SetScript("OnEnterPressed", function()
    DetaurBar.UI.HandleRecipeLink()
end)

DetaurBar.UI.recipesLinkBoxPlaceholder = DetaurBar.UI.recipesLinkBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
DetaurBar.UI.recipesLinkBoxPlaceholder:SetPoint("LEFT", DetaurBar.UI.recipesLinkBox, "LEFT", 6, 0)
DetaurBar.UI.recipesLinkBoxPlaceholder:SetText("Link a recipe from your profession book...")
DetaurBar.UI.recipesLinkBox:SetScript("OnTextChanged", function(self)
    if self:GetText() == "" then
        DetaurBar.UI.recipesLinkBoxPlaceholder:Show()
    else
        DetaurBar.UI.recipesLinkBoxPlaceholder:Hide()
    end
end)

-- ============================================
--  RECIPES: link handling + reagent capture
-- ============================================
function DetaurBar.UI.HandleRecipeLink()
    local text = DetaurBar.UI.recipesLinkBox:GetText()
    if not text or text == "" then return end

    local recipeName = text:match("%[(.-)%]")
    if not recipeName then
        recipeName = text:match("^%s*(.-)%s*$")
    end
    if not recipeName or recipeName == "" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff82c5ff[DetaurBar]|r Invalid recipe link.")
        return
    end
    local craftedItemId = tonumber(text:match("item:(%d+)"))
    if not TradeSkillFrame or not TradeSkillFrame:IsShown() then
        DEFAULT_CHAT_FRAME:AddMessage("|cff82c5ff[DetaurBar]|r Open the profession book with this recipe visible, then link again.")
        return
    end

    -- Capture reagents from the open profession window (TradeSkillFrame).
    -- 3.3.5a: collapsed subclass headers hide their recipes from GetNumTradeSkills,
    -- and the "Have Materials" filter hides un-craftable recipes. Expand/reset and restore.
    local reagents = {}
    local captured = false
    local profession = GetTradeSkillLine and GetTradeSkillLine() or "Unknown"
    if TradeSkillFrame and TradeSkillFrame:IsShown() then
        local collapsedHeaders = {}
        local num = GetNumTradeSkills()
        for i = num, 1, -1 do
            local hName, hType, _, isExpanded = GetTradeSkillInfo(i)
            if hType == "header" and not isExpanded then
                collapsedHeaders[hName] = true
                ExpandTradeSkillSubClass(i)
            end
        end

        local haveMaterialsChecked
        if TradeSkillFrameAvailableFilterCheckButton and TradeSkillOnlyShowMakeable then
            haveMaterialsChecked = TradeSkillFrameAvailableFilterCheckButton:GetChecked()
            if haveMaterialsChecked then
                TradeSkillOnlyShowMakeable(false)
            end
        end

        num = GetNumTradeSkills()
        for i = 1, num do
            local name, tradeType = GetTradeSkillInfo(i)
            if tradeType ~= "header" then
                local matched = false
                if craftedItemId and GetTradeSkillItemLink then
                    local itemLink = GetTradeSkillItemLink(i)
                    local skillItemId = itemLink and tonumber(itemLink:match("item:(%d+)"))
                    if skillItemId and skillItemId == craftedItemId then
                        matched = true
                    end
                end
                if not matched and name == recipeName then
                    matched = true
                end
                if matched then
                    captured = true
                    local n = GetTradeSkillNumReagents(i)
                    for r = 1, n do
                        local rName, rIcon, rCount = GetTradeSkillReagentInfo(i, r)
                        if rName then
                            local reagentId = DetaurBar.UI.GetItemIdFromText(rName)
                            if not reagentId and GetTradeSkillReagentItemLink then
                                local rLink = GetTradeSkillReagentItemLink(i, r)
                                reagentId = rLink and tonumber(rLink:match("item:(%d+)"))
                            end
                            table.insert(reagents, {
                                name = rName,
                                icon = (reagentId and DetaurBar.Data.GetItemTexture(reagentId)) or rIcon,
                                count = rCount,
                                itemId = reagentId,
                            })
                        end
                    end
                    break
                end
            end
        end

        -- Restore the trade skill window state
        if haveMaterialsChecked and TradeSkillOnlyShowMakeable then
            TradeSkillOnlyShowMakeable(true)
        end
        num = GetNumTradeSkills()
        for i = num, 1, -1 do
            local hName, hType, _, isExpanded = GetTradeSkillInfo(i)
            if hType == "header" and collapsedHeaders[hName] and isExpanded then
                CollapseTradeSkillSubClass(i)
            end
        end
    end

    if not captured then
        DEFAULT_CHAT_FRAME:AddMessage("|cff82c5ff[DetaurBar]|r Could not find '" .. recipeName .. "' in the open profession window. Open the profession book with this recipe visible, then link again.")
        return
    end

    DetaurBar.Data.AddRecipe({
        name = recipeName,
        profession = profession,
        icon = craftedItemId and DetaurBar.Data.GetItemTexture(craftedItemId) or nil,
        itemId = craftedItemId,
        reagents = reagents,
    })

    DEFAULT_CHAT_FRAME:AddMessage("|cff82c5ff[DetaurBar]|r Recipe added: " .. recipeName)
    DetaurBar.UI.recipesLinkBox:SetText("")
    DetaurBar.UI.recipesLinkBox:ClearFocus()
    DetaurBar.UI.RefreshTasks()
end

DetaurBar.UI.ShowRecipesPanel = function()
    DetaurBar.UI.recipesPanel:Show()
end

DetaurBar.UI.HideRecipesPanel = function()
    DetaurBar.UI.recipesPanel:Hide()
end

-- ============================================
--  RECIPES: expanded recipe block layout
-- ============================================

-- Latest AH-scanned price (copper) for an item, from the priceHistory table, or nil.
function DetaurBar.UI.GetLatestPrice(itemId)
    if not itemId then return nil end
    local history = DetaurBar.Data.GetPriceHistory(itemId)
    local latestPrice, latestTime
    for tsStr, price in pairs(history) do
        local ts = tonumber(tsStr)
        if ts and (not latestTime or ts > latestTime) then
            latestTime = ts
            latestPrice = price
        end
    end
    return latestPrice
end

-- Compact gold display for copper amounts: "18G", "18G 40S", "40S", "5C".
function DetaurBar.UI.FormatPriceCompact(copper)
    if not copper or copper <= 0 then return nil end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then
        if s > 0 then return g .. "G " .. s .. "S" end
        return g .. "G"
    end
    if s > 0 then
        if c > 0 then return s .. "S " .. c .. "C" end
        return s .. "S"
    end
    return c .. "C"
end

-- Colored "Min XG / Max YG" string from a tracked price item, or nil if no thresholds.
function DetaurBar.UI.BuildThresholdLine(tracked)
    if not tracked then return nil end
    local low = tracked.threshold and tracked.threshold > 0 and tracked.threshold
    local high = tracked.thresholdHigh and tracked.thresholdHigh > 0 and tracked.thresholdHigh
    if not low and not high then return nil end
    local t = ""
    if low then t = t .. "Min |cffffd700" .. low .. "G|r" end
    if high then
        if low then t = t .. "  " end
        t = t .. "Max |cffff8000" .. high .. "G|r"
    end
    return t
end

-- Resolve a reagent's item ID: stored itemId → offline DB name lookup →
-- GetItemInfo(name) link parse → tracked price list name match. Repairs
-- reagent.itemId so the resolved ID persists for future renders (covers gems
-- like "Dragon's Eye" that are absent from the offline item database).
function DetaurBar.UI.ResolveReagentItemId(reagent)
    if not reagent then return nil end
    local rid = reagent.itemId
    if not rid and reagent.name then
        rid = DetaurBar.UI.GetItemIdFromText(reagent.name)
    end
    if not rid and reagent.name then
        local _, link = GetItemInfo(reagent.name)
        rid = link and tonumber(link:match("item:(%d+)"))
    end
    if not rid and reagent.name then
        local items = DetaurBar.Data.GetItems("price")
        for _, item in ipairs(items) do
            local iid = DetaurBar.UI.GetItemIdFromText(item.title)
            if iid then
                local iname = DetaurBar.Data.GetItemName(iid)
                if iname and iname:lower() == reagent.name:lower() then
                    rid = iid
                    break
                end
            end
        end
    end
    if rid and not reagent.itemId then
        reagent.itemId = rid
    end
    return rid
end

-- Sums over all reagents: min/max threshold sums (gold, count-multiplied) and
-- total cost (copper, count-multiplied) from the latest AH price.
-- Entries without a threshold / price are skipped from the respective sum.
function DetaurBar.UI.ComputeRecipeTotals(reagents)
    local minSum, maxSum, costSum = 0, 0, 0
    local hasMin, hasMax, hasCost = false, false, false
    if not reagents then return nil end
    for _, reagent in ipairs(reagents) do
        local rid = DetaurBar.UI.ResolveReagentItemId(reagent)
        local count = reagent.count or 1
        local tracked = rid and DetaurBar.UI.GetItemThresholds(rid)
        if tracked then
            if tracked.threshold and tracked.threshold > 0 then
                minSum = minSum + tracked.threshold * count
                hasMin = true
            end
            if tracked.thresholdHigh and tracked.thresholdHigh > 0 then
                maxSum = maxSum + tracked.thresholdHigh * count
                hasMax = true
            end
        end
        local price = rid and DetaurBar.UI.GetLatestPrice(rid)
        if price and price > 0 then
            costSum = costSum + price * count
            hasCost = true
        end
    end
    return {
        min = hasMin and minSum or nil,
        max = hasMax and maxSum or nil,
        cost = hasCost and costSum or nil,
    }
end

-- Lazily build the recipe header/box child elements on a pooled row.
function DetaurBar.UI.EnsureRecipeElements(row)
    if row.recipeElems then return row.recipeElems end
    local e = {}

    e.subText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    e.subText:SetFont("Fonts\\FRIZQT___CYR.ttf", 9, "OUTLINE")
    e.subText:SetJustifyH("LEFT")
    e.subText:Hide()

    e.priceText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    e.priceText:SetFont("Fonts\\FRIZQT___CYR.ttf", 12, "OUTLINE")
    e.priceText:SetJustifyH("RIGHT")
    e.priceText:Hide()

    e.noDataIcon = row:CreateTexture(nil, "OVERLAY")
    e.noDataIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    e.noDataIcon:SetVertexColor(0.7, 0.7, 0.7, 1.0)
    e.noDataIcon:SetSize(18, 18)
    e.noDataIcon:Hide()

    e.deleteBtn = CreateFrame("Button", nil, row)
    e.deleteBtn:SetSize(14, 14)
    e.deleteBtn:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -15)
    e.deleteBtn:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    e.deleteBtn:SetHighlightTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Highlight")
    e.deleteBtn:SetPushedTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Down")
    e.deleteBtn:SetScript("OnClick", function(self)
        if self.recipeId then
            DetaurBar.Data.DeleteRecipe(self.recipeId)
            if DetaurBar.UI.expandedRecipeId == self.recipeId then
                DetaurBar.UI.expandedRecipeId = nil
            end
            DetaurBar.UI.RefreshTasks()
        end
    end)
    e.deleteBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Delete Recipe", 1.0, 1.0, 1.0)
        GameTooltip:AddLine("Removes this recipe from the list.", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    e.deleteBtn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    e.deleteBtn:Hide()

    e.box = CreateFrame("Frame", nil, row)
    e.box:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 12, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    e.box:SetBackdropColor(0.08, 0.08, 0.08, 0.95)
    e.box:SetBackdropBorderColor(0.45, 0.45, 0.45, 0.9)
    e.box:Hide()
    e.box.ingRows = {}

    e.divider = e.box:CreateTexture(nil, "ARTWORK")
    e.divider:SetTexture(1, 1, 1, 0.3)
    e.divider:SetHeight(1)
    e.divider:Hide()

    e.totalLabel = e.box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    e.totalLabel:SetFont("Fonts\\FRIZQT___CYR.ttf", 11, "OUTLINE")
    e.totalLabel:SetJustifyH("LEFT")
    e.totalLabel:Hide()

    e.totalCostLabel = e.box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    e.totalCostLabel:SetFont("Fonts\\FRIZQT___CYR.ttf", 11, "OUTLINE")
    e.totalCostLabel:SetJustifyH("RIGHT")
    e.totalCostLabel:Hide()

    row.recipeElems = e
    return e
end

-- Lazily create (or reuse) an ingredient row frame inside the box.
local function EnsureIngredientRow(box, index)
    if not box.ingRows then box.ingRows = {} end
    local rows = box.ingRows
    local r = rows[index]
    if r then return r end

    r = {}
    r.frame = CreateFrame("Frame", nil, box)
    r.frame:SetHeight(34)
    r.frame:EnableMouse(true)

    r.icon = r.frame:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(18, 18)
    r.icon:SetPoint("LEFT", r.frame, "LEFT", 0, 3)

    r.name = r.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetFont("Fonts\\FRIZQT___CYR.ttf", 11, "OUTLINE")
    r.name:SetJustifyH("LEFT")

    r.thr = r.frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.thr:SetFont("Fonts\\FRIZQT___CYR.ttf", 9, "OUTLINE")
    r.thr:SetJustifyH("LEFT")
    r.thr:Hide()

    r.price = r.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.price:SetFont("Fonts\\FRIZQT___CYR.ttf", 11, "OUTLINE")
    r.price:SetJustifyH("RIGHT")
    r.price:Hide()

    r.noData = r.frame:CreateTexture(nil, "OVERLAY")
    r.noData:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    r.noData:SetVertexColor(0.7, 0.7, 0.7, 1.0)
    r.noData:SetSize(14, 14)
    r.noData:Hide()

    r.frame:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" and self.ingredientItemId then
            local itemLink = DetaurBar.UI.GetUsableItemLink(self.ingredientItemId)
            if itemLink then
                HandleModifiedItemClick(itemLink)
            end
        end
    end)

    r.frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        local rid = self.ingredientItemId
        if rid then
            local _, serverLink = GetItemInfo(rid)
            if serverLink then
                GameTooltip:SetHyperlink(serverLink)
            else
                local name = DetaurBar.UI.GetOfflineItemNameById(rid)
                GameTooltip:AddLine(name or (self.ingredientName or "?"), 1.0, 1.0, 1.0)
                GameTooltip:AddLine("ID: " .. rid, 0.7, 0.7, 0.7)
            end
        else
            GameTooltip:AddLine(self.ingredientName or "?", 1.0, 1.0, 1.0)
        end
        GameTooltip:AddLine("Click to link to chat", 0.5, 0.5, 0.5)
        DetaurBar.UI.AppendLastScanPriceToTooltip(GameTooltip, rid)
        GameTooltip:Show()
    end)

    r.frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    rows[index] = r
    return r
end

-- Populate and show the framed ingredient box (header sub-elements + totals).
function DetaurBar.UI.RenderRecipeBox(row, e, reagents, width, boxH)
    local box = e.box
    local n = #reagents
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -44)
    box:SetWidth(width - 12)
    box:SetHeight(boxH)
    box:Show()

    local totals = DetaurBar.UI.ComputeRecipeTotals(reagents)
    local y = -4
    for i, reagent in ipairs(reagents) do
        local ing = EnsureIngredientRow(box, i)
        ing.frame:ClearAllPoints()
        ing.frame:SetPoint("TOPLEFT", box, "TOPLEFT", 8, y)
        ing.frame:SetWidth(box:GetWidth() - 16)
        ing.frame:Show()

        local rid = DetaurBar.UI.ResolveReagentItemId(reagent)
        local icon = reagent.icon
        if rid then
            local offlineIcon = DetaurBar.Data.GetItemTexture(rid)
            if offlineIcon then icon = offlineIcon end
        end
        if icon then
            ing.icon:SetTexture(icon)
            ing.icon:Show()
        else
            ing.icon:Hide()
        end

        ing.name:ClearAllPoints()
        ing.name:SetPoint("TOPLEFT", ing.frame, "TOPLEFT", 26, -3)
        ing.name:SetPoint("TOPRIGHT", ing.frame, "TOPRIGHT", -70, -3)
        ing.name:SetText((reagent.count and reagent.count .. "x " or "") .. (reagent.name or "?"))

        local tracked = rid and DetaurBar.UI.GetItemThresholds(rid)
        local thrStr = DetaurBar.UI.BuildThresholdLine(tracked)
        if thrStr then
            ing.thr:ClearAllPoints()
            ing.thr:SetPoint("TOPLEFT", ing.name, "BOTTOMLEFT", 0, -1)
            ing.thr:SetPoint("TOPRIGHT", ing.name, "BOTTOMRIGHT", 0, -1)
            ing.thr:SetText(thrStr)
            ing.thr:Show()
        else
            ing.thr:Hide()
        end

        local latest = rid and DetaurBar.UI.GetLatestPrice(rid)
        if latest and latest > 0 then
            ing.price:ClearAllPoints()
            ing.price:SetPoint("RIGHT", ing.frame, "RIGHT", 0, -6)
            ing.price:SetText(DetaurBar.UI.FormatPriceCompact(latest))
            ing.price:SetTextColor(1.0, 0.82, 0.0, 1.0)
            ing.price:Show()
            ing.noData:Hide()
        else
            ing.price:Hide()
            ing.noData:ClearAllPoints()
            ing.noData:SetPoint("RIGHT", ing.frame, "RIGHT", 0, -6)
            ing.noData:Show()
        end

        ing.frame.ingredientItemId = rid
        ing.frame.ingredientName = reagent.name
        y = y - 34
    end

    for i = n + 1, #box.ingRows do
        box.ingRows[i].frame:Hide()
    end

    e.divider:ClearAllPoints()
    e.divider:SetPoint("TOPLEFT", box, "TOPLEFT", 8, y)
    e.divider:SetWidth(box:GetWidth() - 16)
    e.divider:Show()
    y = y - 5

    local totalStr = nil
    if totals then
        local parts = {}
        if totals.min then table.insert(parts, "|cffffd700" .. totals.min .. "G|r") end
        if totals.max then table.insert(parts, "|cffff8000" .. totals.max .. "G|r") end
        if #parts > 0 then
            totalStr = "Total:  " .. table.concat(parts, " / ")
        end
    end
    if totalStr then
        e.totalLabel:ClearAllPoints()
        e.totalLabel:SetPoint("TOPLEFT", box, "TOPLEFT", 8, y - 5)
        e.totalLabel:SetText(totalStr)
        e.totalLabel:Show()
    else
        e.totalLabel:Hide()
    end

    if totals and totals.cost then
        e.totalCostLabel:ClearAllPoints()
        e.totalCostLabel:SetPoint("TOPRIGHT", box, "TOPRIGHT", -8, y - 5)
        e.totalCostLabel:SetText("Total cost:  |cffffd700" .. (DetaurBar.UI.FormatPriceCompact(totals.cost) or "") .. "|r")
        e.totalCostLabel:Show()
    else
        e.totalCostLabel:Hide()
    end
end

-- Hide only the framed ingredient box area (keeps the header sub-elements visible).
function DetaurBar.UI.ResetRecipeBox(e)
    if not e then return end
    e.divider:Hide()
    e.totalLabel:Hide()
    e.totalCostLabel:Hide()
    e.box:Hide()
    if e.box and e.box.ingRows then
        for _, ing in ipairs(e.box.ingRows) do
            ing.frame:Hide()
        end
    end
end

-- Hide every recipe-specific child element on a pooled row.
function DetaurBar.UI.ResetRecipeElements(row)
    if not row.recipeElems then return end
    local e = row.recipeElems
    e.subText:Hide()
    e.priceText:Hide()
    e.noDataIcon:Hide()
    e.deleteBtn:Hide()
    DetaurBar.UI.ResetRecipeBox(e)
end
