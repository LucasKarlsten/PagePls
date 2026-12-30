local _, addon = ...
local events = CreateFrame("Frame")
local browse, box, bar, pager, back, forward, counter, gap
local page, pages, search = 1, {}, nil
local queued, active, originalWheel, originalWheelEnabled
local fullHeight, savedAnchor, appliedHeight
local refresh

local function schedule()
    if queued or not browse then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        if browse:IsVisible() then refresh() end
    end)
end

local function bottomAnchor()
    for i = 1, box:GetNumPoints() do
        local point, parent, relative, x, y = box:GetPoint(i)
        if point == "BOTTOMRIGHT" then return {point, parent, relative, x, y} end
    end
end

local function resize(height)
    if math.abs(box:GetHeight() - height) < 0.1 then return end
    local a = savedAnchor
    box:SetPoint(a[1], a[2], a[3], a[4], a[5] + fullHeight - height)
end

local function restore()
    if active then
        active = false
        box:SetScript("OnMouseWheel", originalWheel)
        box:EnableMouseWheel(originalWheelEnabled)
        if savedAnchor then resize(fullHeight) end
        bar:SetShown(box:GetDerivedScrollRange() > 0)
    end
    savedAnchor, appliedHeight = nil, nil
    pager:Hide()
    gap:Hide()
end

local minimapButton, icon

local function updateIcon()
    if not icon then return end
    icon:SetDesaturated(not PagePlsDB.enabled)
    icon:SetAlpha(PagePlsDB.enabled and 1 or 0.55)
    if GameTooltip:IsOwned(minimapButton) then
        GameTooltip:SetText("PagePls")
        GameTooltip:AddLine(PagePlsDB.enabled and "|cff66ff66ON|r" or "|cffff6666OFF|r")
        GameTooltip:AddLine("Left-click to toggle LFG paging.", 1, 1, 1)
        GameTooltip:Show()
    end
end

local function setEnabled(enabled)
    PagePlsDB.enabled = enabled
    updateIcon()
    if browse and not enabled then restore() else schedule() end
end

local function createMinimapButton()
    if minimapButton or not Minimap then return end
    local button = CreateFrame("Button", "PagePlsMinimapButton", Minimap)
    minimapButton = button
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:SetPoint("CENTER", Minimap, "CENTER", -79, 0)
    button:RegisterForClicks("LeftButtonUp")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(21, 21)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\AddOns\\PagePls\\Icon.tga")
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_LEFT")
        updateIcon()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnClick", function() setEnabled(not PagePlsDB.enabled) end)
    updateIcon()
end

local function turn(delta)
    local target = math.max(1, math.min(#pages, page + delta))
    if target ~= page then
        page = target
        refresh()
    end
end

local function wheel(_, delta)
    if delta ~= 0 then turn(delta > 0 and -1 or 1) end
end

local function searchKey()
    local category = browse.CategoryDropdown
    local activity = browse.ActivityDropdown
    local ids = {}
    for _, id in ipairs(activity and activity.selectedValues or {}) do ids[#ids + 1] = id end
    table.sort(ids)
    return tostring(category and category:GetValue()) .. "/" .. table.concat(ids, ",")
end

local function update()
    if not PagePlsDB.enabled or box:GetDataProviderSize() == 0 then
        -- A refresh removes the provider temporarily. Keep the requested page.
        restore()
        return
    end
    local key = searchKey()
    if key ~= search then page, search = 1, key end

    local anchor = bottomAnchor()
    if not anchor then restore() return end
    -- Blizzard can reset the anchors when it recalculates scrollbar visibility.
    if not savedAnchor or math.abs(anchor[5] - (savedAnchor[5] + fullHeight - appliedHeight)) > 0.1 then
        savedAnchor, fullHeight = anchor, box:GetHeight()
    else
        fullHeight = fullHeight + box:GetHeight() - appliedHeight
    end
    appliedHeight = box:GetHeight()
    local rows = {}
    for _, node in box:EnumerateDataProvider() do
        local height = box:GetElementExtent(#rows + 1)
        if not height or height <= 0 then restore() return end
        rows[#rows + 1] = {height = height, header = node.data.dividerType ~= nil}
    end
    pages = addon.paginate(rows, math.floor(fullHeight + 0.5)) or {}
    if #pages <= 1 then
        page = 1
        restore()
        return
    end
    page = math.max(1, math.min(page, #pages))
    local current = pages[page]
    if not active then
        originalWheel = box:GetScript("OnMouseWheel")
        originalWheelEnabled = box:IsMouseWheelEnabled()
        active = true
        box:SetScript("OnMouseWheel", wheel)
        box:EnableMouseWheel(true)
    end
    -- Clip exactly at the last complete row. This also lets a short last page
    -- scroll all the way to its first entry without repeating previous rows.
    appliedHeight = current.height
    resize(appliedHeight)
    box:ScrollToOffset(current.offset, true)
    bar:Hide()
    gap:SetHeight(math.max(1, fullHeight - appliedHeight))
    gap:SetShown(fullHeight - appliedHeight > 0.1)
    counter:SetText(("Page %d / %d"):format(page, #pages))
    back:SetEnabled(page > 1)
    forward:SetEnabled(page < #pages)
    pager:Show()
end

local warned
refresh = function()
    local ok, err = pcall(update)
    if not ok then
        if not warned then print("PagePls: " .. tostring(err)) end
        warned = true
        setEnabled(false)
    end
end

local function arrow(direction, side)
    local button = CreateFrame("Button", nil, pager)
    button:SetSize(22, 22)
    button:SetPoint(side)
    local art = direction < 0 and "PrevPage" or "NextPage"
    local path = "Interface\\Buttons\\UI-SpellbookIcon-" .. art
    button:SetNormalTexture(path .. "-Up")
    button:SetPushedTexture(path .. "-Down")
    button:SetDisabledTexture(path .. "-Disabled")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
    button:SetScript("OnClick", function() turn(direction) end)
    return button
end

local function attach()
    local frame = LFGBrowseFrame
    if browse or not frame or not frame.ScrollBox or not frame.ScrollBar then return end
    browse, box, bar = frame, frame.ScrollBox, frame.ScrollBar
    pager = CreateFrame("Frame", nil, browse)
    pager:Hide()
    pager:SetSize(132, 24)
    pager:SetPoint("BOTTOM", browse, "BOTTOM", 0, 18)
    counter = pager:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    counter:SetPoint("CENTER")
    back, forward = arrow(-1, "LEFT"), arrow(1, "RIGHT")
    gap = CreateFrame("Frame", nil, browse)
    gap:Hide()
    gap:SetPoint("TOPLEFT", box, "BOTTOMLEFT")
    gap:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT")
    for _, area in ipairs({gap, pager}) do
        area:EnableMouseWheel(true)
        area:SetScript("OnMouseWheel", wheel)
    end
    browse:HookScript("OnShow", schedule)
    box:HookScript("OnSizeChanged", schedule)
    bar:HookScript("OnShow", schedule)
    hooksecurefunc(box, "SetDataProvider", schedule)
    hooksecurefunc(box, "RemoveDataProvider", schedule)
    -- The tree view registers bound callbacks before this addon loads.
    local view = box:GetView()
    if view and view.Event and view.Event.OnDataChanged then
        view:RegisterCallback(view.Event.OnDataChanged, schedule, events)
    end
    schedule()
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, name)
    if name == "PagePls" then
        PagePlsDB = PagePlsDB or {}
        if PagePlsDB.enabled == nil then PagePlsDB.enabled = true end
    end
    if event == "PLAYER_LOGIN" and PagePlsDB then createMinimapButton() end
    if PagePlsDB and not browse then attach() end
end)

SLASH_PAGEPLS1 = "/pagepls"
SlashCmdList.PAGEPLS = function(input)
    local command = input:lower():match("^%s*(.-)%s*$")
    if command == "debug" and browse then
        print(("PagePls: %d rows, %.1f high, %.1f offset, paging %s"):format(
            box:GetDataProviderSize(), box:GetHeight(), box:GetDerivedScrollOffset(), tostring(active == true)))
    end
    if command == "off" or command == "on" then
        setEnabled(command == "on")
    elseif command == "next" or command == "prev" then
        if active and browse:IsVisible() then turn(command == "next" and 1 or -1) end
        return
    end
    print(("PagePls %s | %s | page %d/%d | /pagepls on, off, prev, next"):format(
        PagePlsDB.enabled and "ON" or "OFF", browse and "LFG attached" or "Open LFG Browse",
        page, math.max(1, #pages)))
end
