-- ====================================================================
-- HỆ THỐNG ANTI-LAVA CHUẨN XÁC & AN TOÀN (HỖ TRỢ LAVA SINH NGẪU NHIÊN)
-- ====================================================================
local LavaManager = {
    Enabled = false,
    -- Weak table: Tự động dọn RAM nếu khối lava ngẫu nhiên/sự kiện bị game xóa đi
    SavedParts = setmetatable({}, { __mode = "k" }),
    Connection = nil
}

local EXCLUDE_WORDS = {"rock", "stone", "wall", "ground", "side", "terrain", "boss", "fix", "cliff"}

local function IsExcluded(fullName)
    for _, word in ipairs(EXCLUDE_WORDS) do
        if fullName:find(word) then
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
    local fullName = string.lower(v:GetFullName())

    local isLavaKeyword = name:find("lava") or name:find("magma") or parentName:find("lava") or parentName:find("magma") or fullName:find("lavaparts")
    local isCrackedLava = (v.Material == Enum.Material.CrackedLava)
    -- Hỗ trợ thêm dung nham sinh ra ở đảo sự kiện (Volcano / Prehistoric)
    local isEventLava = (fullName:find("volcano") or fullName:find("prehistoric"))
        and v.Material == Enum.Material.Neon
        and v:FindFirstChildOfClass("TouchTransmitter") ~= nil

    if isLavaKeyword or isCrackedLava or isEventLava then
        if not IsExcluded(fullName) then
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
            for _, v in ipairs(Workspace:GetDescendants()) do
                if not LavaManager.Enabled then break end
                ProcessLava(v)
            end
        end)

        if not LavaManager.Connection then
            LavaManager.Connection = Workspace.DescendantAdded:Connect(function(v)
                if not LavaManager.Enabled then return end
                if v:IsA("BasePart") then
                    task.delay(0.1, function()
                        ProcessLava(v)
                    end)
                elseif v:IsA("TouchTransmitter") and v.Parent then
                    task.delay(0.05, function()
                        ProcessLava(v.Parent)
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
