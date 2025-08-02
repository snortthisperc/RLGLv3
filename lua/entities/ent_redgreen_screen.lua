AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"

ENT.PrintName = "RLGL Doll (normal)"
ENT.Category = "Red Light Green Light"
ENT.Spawnable = true
ENT.AdminOnly = false

-- Global variables (shared)
RLGLIsActive = false

-- Materials
local RED_MAT = "models/debug/debugwhite"
local GREEN_MAT = "models/debug/debugwhite"

function ENT:Initialize()
    self:SetModel("models/doll/doll_props.mdl")
    
    -- Use numeric values instead of constants
    self:PhysicsInit(6) -- SOLID_VPHYSICS = 6
    self:SetMoveType(6) -- MOVETYPE_VPHYSICS = 6
    self:SetSolid(6)    -- SOLID_VPHYSICS = 6

    self:SetColor(Color(0, 255, 0))
    self:SetMaterial(GREEN_MAT)
    self.IsRedLight = false
end

if SERVER then
    -- Network strings (SERVER ONLY)
    util.AddNetworkString("RLGL_OpenDifficultyUI")
    util.AddNetworkString("RLGL_StartEvent")
    
    -- Server-only variables
    local currentDifficulty = 1 -- Default to Easy
    local difficultySettings = {
        {moveTolerance = 30, redLightMin = 5, redLightMax = 6, greenLightMin = 5, greenLightMax = 5}, -- Easy
        {moveTolerance = 25, redLightMin = 4, redLightMax = 6, greenLightMin = 4, greenLightMax = 6},   -- Normal
        {moveTolerance = 20, redLightMin = 3, redLightMax = 5, greenLightMin = 3, greenLightMax = 5},   -- Hard
        {moveTolerance = 15, redLightMin = 2, redLightMax = 4, greenLightMin = 2, greenLightMax = 4}    -- Extreme
    }

    local allowedRanks = {
        ["senior_moderator"] = true,
        ["admin"] = true,
        ["veteranadmin"] = true,
        ["senioradmin"] = true,
        ["eventhost"] = true,
        ["head_mentor"] = true,
        ["event_manager"] = true,
        ["superadmin"] = true
    }

    function ENT:SetLightState(isRed)
        self.IsRedLight = isRed
        if isRed then
            self:SetColor(Color(255, 0, 0))
            self:SetMaterial(RED_MAT)
            self:EmitSound("red-light.wav", 140)
        else
            self:SetColor(Color(0, 255, 0))
            self:SetMaterial(GREEN_MAT)
            self:EmitSound("green-light.wav", 140)
        end
    end

    function ENT:OnRemove()
        -- Clean up when entity is removed
    end

    local function BroadcastLightState(isRed)
        for _, ent in ipairs(ents.FindByClass("ent_redgreen_screen")) do
            if IsValid(ent) then
                ent:SetLightState(isRed)
            end
        end

        if isRed then
            timer.Simple(0.50, function()
                SetGlobalBool("RLGG_IsRedLight", true)
            end)
        else
            SetGlobalBool("RLGG_IsRedLight", false)
        end
    end

    function IsPlayerParticipant(ply)
        if not IsValid(ply) then return false end
        local activeWeapon = ply:GetActiveWeapon()
        return IsValid(activeWeapon) and activeWeapon:GetClass() == "weapon_redlight_participant"
    end

    function FreezeParticipants(freeze)
        for _, ply in ipairs(player.GetAll()) do
            if IsPlayerParticipant(ply) then
                if freeze then
                    -- Store original move type before freezing
                    ply.OriginalMoveType = ply:GetMoveType()
                    ply:SetMoveType(MOVETYPE_VPHYSICS)
                    ply:Lock() -- Prevents interaction with entities
                else
                    -- Restore original move type
                    if ply.OriginalMoveType then
                        ply:SetMoveType(ply.OriginalMoveType)
                        ply.OriginalMoveType = nil
                    else
                        ply:SetMoveType(MOVETYPE_WALK) -- Default fallback
                    end
                    ply:UnLock() -- Re-enable interaction
                end
            end
        end
    end

    function StartGlobalRLGLTimer()
        RLGLIsActive = true
        RLGLWinners = {}
        
        -- Set global movement tolerance based on difficulty
        SetGlobalFloat("RLGL_MovementTolerance", difficultySettings[currentDifficulty].moveTolerance)

        if timer.Exists("RLGG_GlobalLightTimer") then return end
        
        -- Start with red light and countdown
        BroadcastLightState(true) -- Start with red light
        
        -- Freeze all participants during countdown
        FreezeParticipants(true)
        
        -- Countdown timer
        local countdownTime = 10
        timer.Create("RLGG_CountdownTimer", 1, countdownTime, function()
            -- Display countdown to participants only
            for _, ply in ipairs(player.GetAll()) do
                if IsPlayerParticipant(ply) then
                    ply:PrintMessage(HUD_PRINTCENTER, "Red Light, Green Light Event starts in " .. countdownTime .. " seconds")
                end
            end
            
            countdownTime = countdownTime - 1
            
            -- When countdown ends, unfreeze players and start the normal timer
            if countdownTime <= 0 then
                -- Unfreeze participants
                FreezeParticipants(false)
                
                -- Clear countdown message
                for _, ply in ipairs(player.GetAll()) do
                    if IsPlayerParticipant(ply) then
                        ply:PrintMessage(HUD_PRINTCENTER, "")
                    end
                end
                
                BroadcastLightState(false) -- Switch to green light
                
                -- Create the normal alternating timer with difficulty-based timing
                timer.Create("RLGG_GlobalLightTimer", 1, 0, function()
                    local curState = GetGlobalBool("RLGG_IsRedLight", false)
                    local nextState = not curState
                    
                    BroadcastLightState(nextState)
                    
                    -- Use difficulty settings for timing
                    local settings = difficultySettings[currentDifficulty]
                    local minTime, maxTime
                    
                    if nextState then -- If switching to red light
                        minTime = settings.redLightMin
                        maxTime = settings.redLightMax
                    else -- If switching to green light
                        minTime = settings.greenLightMin
                        maxTime = settings.greenLightMax
                    end
                    
                    local delay = math.random(minTime, maxTime)
                    timer.Adjust("RLGG_GlobalLightTimer", delay, 0)
                end)
            end
        end)
    end

    function StopGlobalRLGLTimer()
        RLGLIsActive = false
        timer.Remove("RLGG_GlobalLightTimer")
        timer.Remove("RLGG_CountdownTimer") -- Remove countdown timer
        
        -- Unfreeze all participants when stopping
        FreezeParticipants(false)
        
        -- Clear any remaining countdown messages
        for _, ply in ipairs(player.GetAll()) do
            if IsPlayerParticipant(ply) then
                ply:PrintMessage(HUD_PRINTCENTER, "")
            end
        end
        
        BroadcastLightState(false)
    end
    
    -- Chat command hook
    hook.Add("PlayerSay", "RLGG_StartCommand", function(ply, text)
        text = string.lower(text)

        if text == "!startrlglevent" then
            local group = ply:GetUserGroup()
            print(ply:Nick() .. " tried to use RLGL command. Group: " .. group)

            if not allowedRanks[group] then
                print("Access denied for group: " .. group)
                return ""
            end

            -- Open the difficulty selection UI for this player
            net.Start("RLGL_OpenDifficultyUI")
            net.Send(ply)
            return ""
        end

        if text == "!stoprlglevent" then
            local group = ply:GetUserGroup()
            if not allowedRanks[group] then
                return ""
            end

            StopGlobalRLGLTimer()
            ply:ChatPrint("[RLGL] Red Light Green Light event has ended.")
            return ""
        end
    end)

    -- Network message handler
    net.Receive("RLGL_StartEvent", function(len, ply)
        local group = ply:GetUserGroup()
        if not allowedRanks[group] then return end
        
        -- Get selected difficulty
        local difficulty = net.ReadInt(8)
        if difficulty < 1 or difficulty > #difficultySettings then
            difficulty = 2 -- Default to Normal if invalid
        end
        
        -- Set current difficulty
        currentDifficulty = difficulty
        
        -- THIS IS IMPORTANT - set the global tolerance value immediately
        SetGlobalFloat("RLGL_MovementTolerance", difficultySettings[currentDifficulty].moveTolerance)
        
        -- Start the event
        StartGlobalRLGLTimer()
        
        -- Announce difficulty to all players
        local difficultyNames = {"Easy", "Normal", "Hard", "Extreme"}
        for _, player in ipairs(player.GetAll()) do
            player:ChatPrint("[RLGL] Red Light Green Light event has started on " .. difficultyNames[difficulty] .. " difficulty.")
        end
    end)

end
