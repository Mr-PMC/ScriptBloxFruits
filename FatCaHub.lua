-- ====================================================================
-- 1. DỊCH VỤ HỆ THỐNG ROBLOX (ROBLOX SERVICES)
-- ====================================================================
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local CoreGui = game:GetService("CoreGui")
local Stats = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")

local ParentGui = (gethui and gethui()) or CoreGui

-- ====================================================================
-- 2. KIỂM TRA MAP & SEA CHECK
-- ====================================================================
local MAP_SEAS = {
    [2753915549] = 1,      -- Sea 1
    [85211729168715] = 1,  -- Sea 1 Sub-place
    [79091703265657] = 2,  -- Sea 2
    [100117331123089] = 3   -- Sea 3
}

local currentSea = MAP_SEAS[game.PlaceId]
if not currentSea then
    Players.LocalPlayer:Kick("PlaceId không hợp lệ!")
    return
end

-- ====================================================================
-- 3. QUẢN LÝ NHÂN VẬT & MÁY CHỦ (CHARACTER MANAGER SYSTEM)
-- ====================================================================
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = Workspace.CurrentCamera
local CharacterManager = {}

function CharacterManager.Get()
    local char = LocalPlayer.Character
    if not char or not char:IsDescendantOf(Workspace) then return nil, nil, nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and hum and hum.Health > 0 and root:IsDescendantOf(Workspace) then
        return char, root, hum
    end
    return nil, nil, nil
end

-- ====================================================================
-- 4. REMOTES & NET MODULE
-- ====================================================================
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
local CommF = Remotes and Remotes:WaitForChild("CommF_", 10)
local CommE = Remotes and Remotes:WaitForChild("CommE", 10)

local EnemiesFolder = Workspace:WaitForChild("Enemies", 10)
local NPCsFolder = Workspace:WaitForChild("NPCs", 10)

local ModulesFolder = ReplicatedStorage:WaitForChild("Modules", 10)
local NetFolder = ModulesFolder and ModulesFolder:WaitForChild("Net", 10)

local RegisterAttack = NetFolder and NetFolder:WaitForChild("RE/RegisterAttack", 10)
local RegisterHit = NetFolder and NetFolder:WaitForChild("RE/RegisterHit", 10)

local function GetNetRemotes()
    return (RegisterAttack ~= nil) and (RegisterHit ~= nil)
end

-- ====================================================================
-- 5. KHỞI TẠO FRAMEWORK FLUENT UI & TABS
-- ====================================================================
local function SafeLoad(url, name)
    local ok, src = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok or type(src) ~= "string" or #src == 0 then
        warn("[Fat Cat Hub] Không tải được " .. name)
        return nil
    end
    local fn, loadErr = loadstring(src)
    if not fn then
        warn("[Fat Cat Hub] Lỗi biên dịch " .. name .. ":", loadErr)
        return nil
    end
    local runOk, mod = pcall(fn)
    if not runOk then
        warn("[Fat Cat Hub] Lỗi thực thi " .. name .. ":", mod)
        return nil
    end
    return mod
end

local Fluent = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/main.lua", "FluentUI")
local SaveManager = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/Addons/SaveManager.lua", "SaveManager")
local InterfaceManager = SafeLoad("https://raw.githubusercontent.com/Mr-PMC/FluentUI/refs/heads/master/Addons/InterfaceManager.lua", "InterfaceManager")

if not Fluent or type(Fluent.CreateWindow) ~= "function" then
    warn("[Fat Cat Hub] FluentUI không khả dụng, dừng khởi tạo.")
    return
end

local Window = Fluent:CreateWindow({
    Title = "Fat Cat Hub",
    SubTitle = "v2.5 Full Edition | Sea " .. tostring(currentSea),
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 320),
    Acrylic = true,
    ToggleIcon = "rbxassetid://13717478897",
    ToggleIconSize = UDim2.fromOffset(40, 40),
})

local TabDefinitions = {
    {"Info", "Info", "user"},
    {"Shop", "Shop", "shopping-cart"},
    {"Farm", "Farm", "sword"},
    {"Event", "Event", "calendar"},
    {"StackFarming", "Stack Farming", "layers"},
    {"QuestItem", "Quest & Item", "scroll"},
    {"ServerHopFarm", "Hop Server & Farm", "server"},
    {"ESPStats", "ESP & Stats", "eye"},
    {"FruitRaid", "Fruits & Raid", "apple"},
    {"TeleportPvP", "Teleport & PvP", "map-pin"},
    {"UpgradeRace", "Upgrade Race", "git-fork"},
    {"DracoPrehistoric", "Draco & Prehistoric", "bone"},
    {"SeaEvent", "Sea Events", "waves"},
    {"SettingUI", "Settings & UI", "settings"},
    {"DiscordWebhook", "Discord Webhook", "bell"}
}

local Tabs = {}
for _, tabData in ipairs(TabDefinitions) do
    local okTab, tab = pcall(function()
        return Window:AddTab({ Title = tabData[2], Icon = tabData[3] })
    end)
    if okTab and tab then
        Tabs[tabData[1]] = tab
    else
        warn("[Fat Cat Hub] Lỗi tạo tab:", tabData[1])
    end
end

local DEFAULT_CONFIG = "BloxFruit_" .. LocalPlayer.Name
local autoSaveActive = true

-- ====================================================================
-- 6. CHỖ CODE CÁC HÀM CHẠY LÀM VIỆC CHÍNH
-- ====================================================================
LocalPlayer.Idled:Connect(function()
    if Fluent.Options and Fluent.Options.AntiAFK and Fluent.Options.AntiAFK.Value then
        pcall(function()
            VirtualUser:Button2Down(Vector2.new(0, 0), Camera.CFrame)
            task.wait(1)
            VirtualUser:Button2Up(Vector2.new(0, 0), Camera.CFrame)
        end)
    end
end)

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if Fluent.Options and Fluent.Options.AutoBuso and Fluent.Options.AutoBuso.Value then
                local char, root, hum = CharacterManager.Get()
                if char and hum and hum.Health > 0 then
                    if not char:FindFirstChild("HasBuso") and CommF then
                        CommF:InvokeServer("Buso")
                    end
                end
            end
        end)
    end
end)

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if Fluent.Options and Fluent.Options.AutoKen and Fluent.Options.AutoKen.Value then
                local char, root, hum = CharacterManager.Get()
                if char and hum and hum.Health > 0 then
                    local isKenActive = LocalPlayer:GetAttribute("KenActive")
                    if not isKenActive and CommE then
                        CommE:FireServer("Ken", true)
                    end
                end
            end
        end)
    end
end)

RunService.Stepped:Connect(function()
    pcall(function()
        if Fluent.Options and Fluent.Options.Noclip and Fluent.Options.Noclip.Value then
            local char = LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                        part.CanCollide = false
                    end
                end
            end
        end
    end)
end)

-- --- TÍNH NĂNG 1: AUTO FOLLOW / TWEEN ĐẾN NGƯỜI CHƠI (CHUẨN HUB LỚN) ---
local AutoFollowPlayerEnabled = false
local selectedTargetPlayer = nil
local CurrentTween = nil
local NoclipConnection = nil

local function StopTweenToPlayer()
    if CurrentTween then
        pcall(function() CurrentTween:Cancel() end)
        CurrentTween = nil
    end
    if NoclipConnection then
        NoclipConnection:Disconnect()
        NoclipConnection = nil
    end
end

local function StartTweenToPlayer(targetPlayerName)
    StopTweenToPlayer()
    
    -- Bật noclip khi bay để không kẹt tường
    NoclipConnection = RunService.Stepped:Connect(function()
        pcall(function()
            local char = LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end)
    end)
    
    task.spawn(function()
        while AutoFollowPlayerEnabled do
            pcall(function()
                local targetP = Players:FindFirstChild(targetPlayerName)
                if targetP and targetP.Character and targetP.Character:FindFirstChild("HumanoidRootPart") then
                    local char, root, hum = CharacterManager.Get()
                    if char and root then
                        local targetRoot = targetP.Character.HumanoidRootPart
                        local targetCF = targetRoot.CFrame + Vector3.new(0, 30, 0) -- Độ cao 30 studs an toàn
                        
                        local distance = (root.Position - targetCF.Position).Magnitude
                        local speed = 350
                        local timeTravel = distance / speed
                        
                        StopTweenToPlayer()
                        
                        -- Chạy lại noclip
                        NoclipConnection = RunService.Stepped:Connect(function()
                            pcall(function()
                                for _, part in ipairs(char:GetDescendants()) do
                                    if part:IsA("BasePart") then part.CanCollide = false end
                                end
                            end)
                        end)
                        
                        local tweenInfo = TweenInfo.new(timeTravel, Enum.EasingStyle.Linear)
                        CurrentTween = TweenService:Create(root, tweenInfo, {CFrame = targetCF})
                        CurrentTween:Play()
                        task.wait(timeTravel)
                    end
                end
            end)
            task.wait(0.1)
        end
        StopTweenToPlayer()
    end)
end

-- --- TÍNH NĂNG 2: NHẢY VÔ HẠN (CHUẨN HUB LỚN) ---
local InfJumpEnabled = false
UserInputService.JumpRequest:Connect(function()
    if InfJumpEnabled then
        local _, _, hum = CharacterManager.Get()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- ====================================================================
-- HỆ THỐNG ANTI-LAVA
-- ====================================================================
local LavaManager = {
    Enabled = false,
    SavedParts = {},
    Connection = nil
}

local EXCLUDE_WORDS = {"rock", "stone", "wall", "ground", "side", "terrain", "boss", "fix", "cliff"}

local function IsExcluded(name, parentName)
    local combined = name .. " " .. parentName
    for _, word in ipairs(EXCLUDE_WORDS) do
        if combined:find(word) then
            return true
        end
    end
    return false
end

local function ProcessLava(v)
    if not LavaManager.Enabled or not v or not v:IsA("BasePart") then return false end
    
    local name = string.lower(v.Name)
    local parent = v.Parent
    local parentName = parent and string.lower(parent.Name) or ""
    
    if (name:find("lava") or name:find("magma") or parentName:find("lava") or parentName:find("magma")) then
        if not IsExcluded(name, parentName) then
            if not LavaManager.SavedParts[v] then
                LavaManager.SavedParts[v] = {v.Transparency, v.CanTouch, v.CanQuery}
            end
            
            pcall(function()
                v.CanTouch = false
                v.CanQuery = false
                v.Transparency = 0.5
                
                for _, child in ipairs(v:GetChildren()) do
                    if child:IsA("TouchTransmitter") then
                        child:Destroy()
                    end
                end
            end)
            return true
        end
    end
    return false
end

function LavaManager.SetEnabled(state)
    LavaManager.Enabled = state
    
    if state then
        task.spawn(function()
            for _, v in pairs(Workspace:GetDescendants()) do
                if not LavaManager.Enabled then break end
                ProcessLava(v)
            end
        end)
        
        if not LavaManager.Connection then
            LavaManager.Connection = Workspace.DescendantAdded:Connect(function(v)
                if LavaManager.Enabled then
                    task.spawn(function()
                        task.wait(0.1)
                        ProcessLava(v)
                    end)
                end
            end)
        end
    else
        if LavaManager.Connection then
            LavaManager.Connection:Disconnect()
            LavaManager.Connection = nil
        end
        
        for part, data in pairs(LavaManager.SavedParts) do
            if part and part.Parent then
                pcall(function()
                    part.Transparency = data[1]
                    part.CanTouch = data[2]
                    part.CanQuery = data[3]
                end)
            end
        end
        table.clear(LavaManager.SavedParts)
    end
end

-- ====================================================================
-- 7. GIAO DIỆN HIỆN TRÊN MÀN HÌNH VÀ CÁC HÀM LÀM VIỆC PHỤ
-- ====================================================================
local function BuildUI()
    if Tabs.TeleportPvP then
        Tabs.TeleportPvP:AddSection("PvP Mechanics")
        Tabs.TeleportPvP:AddToggle("Noclip", {
            Title = "No Clip",
            Description = "Đi xuyên tường/vật cản",
            Default = false
        })
        
        Tabs.TeleportPvP:AddSection("Player Teleport & Follow")
        
        local function GetPlayerList()
            local list = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then
                    table.insert(list, p.Name)
                end
            end
            if #list == 0 then table.insert(list, "Trống") end
            return list
        end
        
        local playerDropdown = Tabs.TeleportPvP:AddDropdown("SelectPlayerTarget", {
            Title = "Chọn người chơi",
            Values = GetPlayerList(),
            Default = 1,
            Multi = false,
            Text = "Chọn..."
        })
        
        playerDropdown:OnChanged(function(value)
            if value ~= "Trống" then
                selectedTargetPlayer = value
                if AutoFollowPlayerEnabled and selectedTargetPlayer then
                    StartTweenToPlayer(selectedTargetPlayer)
                end
            end
        end)
        
        Tabs.TeleportPvP:AddButton({
            Title = "Làm mới danh sách người chơi",
            Description = "Quét lại danh sách player trong server",
            Callback = function()
                playerDropdown:SetValues(GetPlayerList())
                Fluent:Notify({ Title = "Refresh", Content = "Đã cập nhật danh sách người chơi!", Duration = 3 })
            end
        })
        
        Tabs.TeleportPvP:AddToggle("AutoFollowToggle", {
            Title = "Bay đến / Bám theo người chơi",
            Description = "Bật để tự động bay bám theo, tắt để dừng ngay lập tức",
            Default = false
        }):OnChanged(function(v)
            AutoFollowPlayerEnabled = v
            if v then
                if not selectedTargetPlayer and playerDropdown.Value and playerDropdown.Value ~= "Trống" then
                    selectedTargetPlayer = playerDropdown.Value
                end
                
                if selectedTargetPlayer and selectedTargetPlayer ~= "Trống" then
                    StartTweenToPlayer(selectedTargetPlayer)
                    Fluent:Notify({ Title = "Auto Follow", Content = "Đang bay theo " .. selectedTargetPlayer, Duration = 3 })
                else
                    Fluent:Notify({ Title = "Lỗi", Content = "Vui lòng chọn người chơi trước!", Duration = 3 })
                end
            else
                StopTweenToPlayer()
                Fluent:Notify({ Title = "Auto Follow", Content = "Đã dừng bay theo người chơi!", Duration = 2 })
            end
        end)
        
        Tabs.TeleportPvP:AddSection("Movement Extra")
        Tabs.TeleportPvP:AddToggle("InfiniteJump", {
            Title = "Nhảy liên tục trên không",
            Description = "Nhảy liên tục không bị rớt xuống đất",
            Default = false
        }):OnChanged(function(v)
            InfJumpEnabled = v
        end)
    end

    if Tabs.SettingUI then
        Tabs.SettingUI:AddSection("World & Protection")
        local removeLava = Tabs.SettingUI:AddToggle("RemoveLava", {
            Title = "Remove Lava",
            Description = "Vô hiệu hóa toàn bộ dung nham gây sát thương",
            Default = false
        })
        removeLava:OnChanged(function(v)
            LavaManager.SetEnabled(v)
        end)

        Tabs.SettingUI:AddSection("Config File")
        Tabs.SettingUI:AddButton({
            Title = "Reset Config",
            Description = "Xóa tệp cấu hình đã lưu",
            Callback = function()
                autoSaveActive = false
                pcall(function()
                    local filePath = "FatCatHub/settings/" .. DEFAULT_CONFIG .. ".json"
                    if isfile and isfile(filePath) then
                        delfile(filePath)
                    end
                end)
                Fluent:Notify({
                    Title = "Fat Cat Hub",
                    Content = "Config deleted!",
                    Duration = 5
                })
            end
        })

        Tabs.SettingUI:AddSection("Automation & Protection")
        Tabs.SettingUI:AddToggle("AutoBuso", {
            Title = "Auto Turn On Buso",
            Description = "Tự động bật Haki Vũ Trang",
            Default = true
        })

        Tabs.SettingUI:AddToggle("AutoKen", {
            Title = "Auto Turn On Ken",
            Description = "Tự động bật Haki Quan Sát",
            Default = true
        })

        Tabs.SettingUI:AddToggle("AntiAFK", {
            Title = "Anti AFK",
            Description = "Chống văng game khi treo máy",
            Default = true
        })
    end
end

local function SetupConfigManager()
    if not SaveManager or not InterfaceManager or not Tabs.SettingUI then
        return
    end

    pcall(function()
        SaveManager:SetLibrary(Fluent)
        InterfaceManager:SetLibrary(Fluent)
        SaveManager:SetFolder("FatCatHub")
        InterfaceManager:SetFolder("FatCatHub")
        SaveManager:IgnoreThemeSettings()
        SaveManager:SetIgnoreIndexes({})
    end)

    local ok, err = pcall(function()
        InterfaceManager:BuildInterfaceSection(Tabs.SettingUI)
    end)
    if not ok then
        warn("[Fat Cat Hub] InterfaceManager lỗi:", err)
    end

    pcall(function()
        SaveManager:Load(DEFAULT_CONFIG)
    end)

    local saveThread = nil
    local function RequestAutoSave()
        if not autoSaveActive then return end
        if saveThread then task.cancel(saveThread) end

        saveThread = task.delay(0.5, function()
            pcall(function()
                SaveManager:Save(DEFAULT_CONFIG)
            end)
        end)
    end

    task.defer(function()
        for _, option in pairs(Fluent.Options or {}) do
            if type(option) == "table" and option.OnChanged then
                if type(option.OnChanged) == "function" then
                    option:OnChanged(RequestAutoSave)
                elseif type(option.OnChanged) == "table" and type(option.OnChanged.Connect) == "function" then
                    option.OnChanged:Connect(RequestAutoSave)
                end
            end
        end
    end)
end

BuildUI()
SetupConfigManager()

pcall(function()
    Window:SelectTab(1)
end)

Fluent:Notify({
    Title = "Fat Cat Hub",
    Content = "Fat Cat Hub v2.5 - Tải Hoàn Tất!",
    Duration = 5
})
