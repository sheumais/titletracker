TitleTracker = TitleTracker or {}
TitleTracker.name = "TitleTracker"
TitleTracker.owned_titles = {}
TitleTracker.num_owned_titles = GetNumTitles()
TitleTracker.titles = {}
TT = TitleTracker

function TT.CalculateTitlesOwned()
    local numAchievements = 5000
    TT.titles = {}
    TT.owned_titles = {}

    for achievementId = 1, numAchievements do
        local hasReward, titleName = GetAchievementRewardTitle(achievementId)
        if achievementId == 935 then hasReward = true titleName = "Former Emperor" end
        if hasReward and titleName and titleName ~= "" then
            table.insert(TT.titles, titleName)
        end
    end
    TT.num_titles = #TT.titles

    for title, t in pairs(TITLE_MANAGER.titles) do 
        table.insert(TT.owned_titles, title)
    end
end

local wm = WINDOW_MANAGER
local uiWidth, uiHeight = 450, 600

function TT.ShowTitles()
    if TT.window then
        TT.window:SetHidden(false)
        TT.RefreshTitleList()
        return
    end
    TT.CalculateTitlesOwned()

    TT.window = wm:CreateTopLevelWindow("TT_Window")
    TT.window:SetDimensions(uiWidth, uiHeight)
    TT.window:SetAnchor(CENTER, GuiRoot, CENTER, 0, 0)
    TT.window:SetMovable(true)
    TT.window:SetClampedToScreen(true)
    TT.window:SetHidden(false)
    TT.window:SetMouseEnabled(true)

    TT.bg = wm:CreateControl(nil, TT.window, CT_BACKDROP)
    TT.bg:SetAnchorFill()
    TT.bg:SetCenterColor(0, 0, 0, 0.7)
    TT.bg:SetEdgeColor(0, 0, 0, 1)

    TT.closeBtn = wm:CreateControlFromVirtual("TT_CloseButton", TT.window, "ZO_CloseButton")
    TT.closeBtn:SetAnchor(TOPRIGHT, TT.window, TOPRIGHT, -5, 5)
    TT.closeBtn:SetHandler("OnClicked", function()
        TT.window:SetHidden(true)
    end)

    TT.titleLabel = wm:CreateControl(nil, TT.window, CT_LABEL)
    TT.titleLabel:SetFont("ZoFontWinH1")
    TT.titleLabel:SetText("Title Tracker (" .. TT.num_owned_titles .. "/" .. #TT.titles .. ")")
    TT.titleLabel:SetAnchor(TOP, TT.window, TOP, 0, 10)

    TT.hideCompleted = false
    TT.checkBox = wm:CreateControlFromVirtual("TT_HideCompletedCheck", TT.window, "ZO_CheckButton")
    TT.checkBox:SetAnchor(TOPLEFT, TT.window, TOPLEFT, 20, 15)
    ZO_CheckButton_SetToggleFunction(TT.checkBox, function(control, checked)
        TT.hideCompleted = checked
        TT.RefreshTitleList()
    end)


    TT.scroll = wm:CreateControlFromVirtual("TT_Scroll", TT.window, "ZO_ScrollContainer")
    TT.scroll:SetAnchor(TOPLEFT, TT.window, TOPLEFT, 20, 50)
    TT.scroll:SetDimensions(uiWidth - 40, uiHeight - 70)
    TT.scrollChild = TT.scroll:GetNamedChild("ScrollChild")

    TT.titleLabels = {}

    TT.RefreshTitleList()
end

local numAchievements = MAX_ACHIEVEMENTS * 1.5

function TT.RefreshTitleList()
    if not TT.scrollChild then return end

    local scrollChild = TT.scrollChild

    local titleMap = {}
    for achievementId = 1, numAchievements do
        local hasReward, titleName = GetAchievementRewardTitle(achievementId)
        if achievementId == 935 then hasReward = true titleName = "Former Emperor" end
        if hasReward and titleName and titleName ~= "" then
            titleMap[titleName] = achievementId
        end
    end

    local yOffset = 0
    local labelIndex = 1

        for _, titleName in ipairs(TT.titles) do
        local owned = false
        for _, ownedTitle in ipairs(TT.owned_titles) do
            if ownedTitle == titleName then
                owned = true
                break
            end
        end

        if not (TT.hideCompleted and owned) then
            local label = TT.titleLabels[labelIndex]
            if not label then
                label = wm:CreateControl(nil, scrollChild, CT_LABEL)
                label:SetFont("ZoFontGame")
                label:SetMouseEnabled(true)
                TT.titleLabels[labelIndex] = label
            end

            label:ClearAnchors()
            label:SetAnchor(TOPLEFT, scrollChild, TOPLEFT, 0, yOffset)
            label:SetText(titleName)
            label:SetColor(owned and 0 or 1, owned and 1 or 0, 0, 1)
            label:SetHidden(false)

            label.achievementId = titleMap[titleName]

            if not label.initializedHandlers then
                label:SetHandler("OnMouseEnter", function(self)
                    local achId = self.achievementId
                    if not achId then return end
                    local name, description = GetAchievementInfo(achId)
                    InitializeTooltip(InformationTooltip, self, TOPRIGHT, 0, 0)
                    SetTooltipText(InformationTooltip, string.format(
                        "|cFFFFFF%s|r\n\n%s", name or "Unknown Achievement", description or ""
                    ))
                end)

                label:SetHandler("OnMouseExit", function()
                    ClearTooltip(InformationTooltip)
                end)

                label:SetHandler("OnMouseUp", function(self, button, upInside)
                    if button == MOUSE_BUTTON_INDEX_LEFT and upInside and self.achievementId then
                        ACHIEVEMENTS:ShowAchievement(self.achievementId)
                    end
                end)

                label.initializedHandlers = true
            end

            yOffset = yOffset + 20
            labelIndex = labelIndex + 1
        end
    end

    for i = labelIndex, #TT.titleLabels do
        TT.titleLabels[i]:SetHidden(true)
    end
end

local function OnAddOnLoaded(_, name)
    if name ~= TT.name then return end
    EVENT_MANAGER:UnregisterForEvent(TT.name, EVENT_ADD_ON_LOADED)
    SLASH_COMMANDS["/titlemap"] = TT.ShowTitles
end

EVENT_MANAGER:RegisterForEvent(TT.name, EVENT_ADD_ON_LOADED, OnAddOnLoaded)
