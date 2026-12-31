-- ====================================================================
-- HỆ THỐNG ANTI-LAVA HOẠT ĐỘNG CHUẨN XÁC TRÊN FLUENT UI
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
        -- Chạy quét ngay lập tức bằng task.spawn để không bị lag giao diện
        task.spawn(function()
            for _, v in pairs(Workspace:GetDescendants()) do
                if not LavaManager.Enabled then break end
                ProcessLava(v)
            end
        end)
        
        -- Radar tự động bắt lava mới sinh ra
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
