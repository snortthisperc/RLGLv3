-- lua/autorun/client/cl_rlgl_ui.lua
if CLIENT then
    local PANEL = {}

    local selectedDifficulty = 1 
    local difficultyLevels = {
        {name = "Demo", moveTolerance = 30, redLightMin = 5, redLightMax = 6, greenLightMin = 5, greenLightMax = 6, color = Color(100, 200, 255)},
        {name = "Easy", moveTolerance = 25, redLightMin = 4, redLightMax = 6, greenLightMin = 4, greenLightMax = 6, color = Color(100, 255, 100)},
        {name = "Hard", moveTolerance = 20, redLightMin = 3, redLightMax = 5, greenLightMin = 3, greenLightMax = 5, color = Color(255, 200, 100)},
        {name = "Extreme", moveTolerance = 15, redLightMin = 2, redLightMax = 4, greenLightMin = 2, greenLightMax = 4, color = Color(255, 100, 100)}
    }

    -- Helper function to draw circles
    local function DrawCircle(x, y, radius, segments)
        local circle = {}
        segments = segments or 32
        
        for i = 0, segments do
            local angle = (i / segments) * math.pi * 2
            table.insert(circle, {
                x = x + math.cos(angle) * radius,
                y = y + math.sin(angle) * radius
            })
        end
        
        for i = 1, #circle - 1 do
            surface.DrawLine(circle[i].x, circle[i].y, circle[i + 1].x, circle[i + 1].y)
        end
    end

    -- Animation helper functions
    local function EaseInOutCubic(t)
        return t < 0.5 and 4 * t * t * t or 1 - math.pow(-2 * t + 2, 3) / 2
    end

    local function EaseOutBounce(t)
        local n1 = 7.5625
        local d1 = 2.75
        
        if t < 1 / d1 then
            return n1 * t * t
        elseif t < 2 / d1 then
            t = t - 1.5 / d1
            return n1 * t * t + 0.75
        elseif t < 2.5 / d1 then
            t = t - 2.25 / d1
            return n1 * t * t + 0.9375
        else
            t = t - 2.625 / d1
            return n1 * t * t + 0.984375
        end
    end

    function PANEL:Init()
        self:SetSize(800, 700)
        self:Center()
        self:SetTitle("")
        self:ShowCloseButton(true)
        self:SetDraggable(false)
        
        -- Animation variables
        self.animStartTime = CurTime()
        self.cardAnimDelay = 0
        self.graphAnimDelay = 0.3
        self.buttonAnimDelay = 0.6
        
        -- Particle system for background
        self.particles = {}
        for i = 1, 20 do
            table.insert(self.particles, {
                x = math.random(0, 800),
                y = math.random(0, 600),
                vx = math.random(-20, 20),
                vy = math.random(-20, 20),
                size = math.random(2, 6),
                alpha = math.random(30, 80)
            })
        end
        
        self:CreateComponents()
        
        -- Fade in effect with scale
        self:SetAlpha(0)
        self:AlphaTo(255, 0.8, 0)
    end

    function PANEL:CreateComponents()
        -- Main container
        self.container = vgui.Create("DPanel", self)
        self.container:Dock(FILL)
        self.container.Paint = function(s, w, h) self:PaintBackground(w, h) end
        
        -- Title section
        self:CreateTitleSection()
        
        -- Content area
        self.contentArea = vgui.Create("DPanel", self.container)
        self.contentArea:SetPos(50, 120)
        self.contentArea:SetSize(700, 420)
        self.contentArea.Paint = function() end
        
        -- Left side - Difficulty cards
        self:CreateDifficultyCards()
        
        -- Right side - Graph visualization
        self:CreateGraphVisualization()
        
        -- Bottom - Start button
        self:CreateStartButton()
    end

    function PANEL:CreateTitleSection()
        self.titlePanel = vgui.Create("DPanel", self.container)
        self.titlePanel:SetPos(0, 20)
        self.titlePanel:SetSize(800, 80)
        self.titlePanel.Paint = function(s, w, h)
            local animTime = math.min((CurTime() - self.animStartTime) / 1.0, 1)
            local eased = EaseInOutCubic(animTime)
            
            -- Animated title slide in from top
            local titleY = Lerp(eased, -50, 25)
            local titleAlpha = eased * 255
            
            -- Main title with glow effect
            for i = 1, 3 do
                local glowAlpha = (titleAlpha * 0.3) / i
                draw.SimpleText("RED LIGHT, GREEN LIGHT", "DermaLarge", w/2 + i, titleY + i, 
                    Color(255, 100, 100, glowAlpha), TEXT_ALIGN_CENTER)
            end
            draw.SimpleText("RED LIGHT, GREEN LIGHT", "DermaLarge", w/2, titleY, 
                Color(255, 255, 255, titleAlpha), TEXT_ALIGN_CENTER)
            
            -- Subtitle
            local subtitleY = Lerp(eased, -30, 50)
            draw.SimpleText("Choose Your Challenge", "DermaDefault", w/2, subtitleY, 
                Color(200, 200, 255, titleAlpha * 0.8), TEXT_ALIGN_CENTER)
        end
    end

    function PANEL:CreateDifficultyCards()
        self.difficultyCards = {}
        
        for i, diff in ipairs(difficultyLevels) do
            local card = vgui.Create("DButton", self.contentArea)
            card:SetSize(320, 80)
            card:SetPos(20, (i-1) * 90 + 10)
            card:SetText("")
            
            card.selected = (i == selectedDifficulty)
            card.hoverAnim = 0
            card.selectAnim = card.selected and 1 or 0
            
            card.Paint = function(s, w, h)
                -- Card animation timing
                local cardDelay = self.cardAnimDelay + (i-1) * 0.1
                local animTime = math.max(0, math.min((CurTime() - self.animStartTime - cardDelay) / 0.6, 1))
                local slideEase = EaseOutBounce(animTime)
                
                -- Slide in from left
                local cardX = Lerp(slideEase, -w, 0)
                local cardAlpha = animTime * 255
                
                -- Hover animation
                if s:IsHovered() and s.hoverAnim < 1 then
                    s.hoverAnim = math.min(s.hoverAnim + FrameTime() * 4, 1)
                elseif not s:IsHovered() and s.hoverAnim > 0 then
                    s.hoverAnim = math.max(s.hoverAnim - FrameTime() * 4, 0)
                end
                
                -- Selection animation
                local targetSelect = s.selected and 1 or 0
                s.selectAnim = Lerp(FrameTime() * 8, s.selectAnim, targetSelect)
                
                -- Card background with depth
                local baseColor = ColorAlpha(diff.color, 40 + s.hoverAnim * 20 + s.selectAnim * 40)
                local borderColor = ColorAlpha(diff.color, 100 + s.hoverAnim * 100 + s.selectAnim * 155)
                
                -- Shadow
                draw.RoundedBox(12, cardX + 4, 4, w, h, Color(0, 0, 0, cardAlpha * 0.3))
                
                -- Main card
                draw.RoundedBox(12, cardX, 0, w, h, baseColor)
                
                -- Animated border
                local borderWidth = 2 + s.selectAnim * 2
                for j = 1, borderWidth do
                    local alpha = borderColor.a / borderWidth
                    draw.RoundedBox(12, cardX - j, -j, w + j*2, h + j*2, 
                        Color(borderColor.r, borderColor.g, borderColor.b, alpha))
                end
                
                -- Content
                if animTime > 0 then
                    -- Difficulty name
                    draw.SimpleText(diff.name, "DermaLarge", cardX + 20, 15, 
                        Color(255, 255, 255, cardAlpha), TEXT_ALIGN_LEFT)
                    
                    -- Stats
                    local statsText = string.format("Tolerance: %.0f | Red: %d-%ds | Green: %d-%ds", 
                        diff.moveTolerance, diff.redLightMin, diff.redLightMax, diff.greenLightMin, diff.greenLightMax)
                    draw.SimpleText(statsText, "DermaDefault", cardX + 20, 45, 
                        Color(200, 200, 200, cardAlpha * 0.9), TEXT_ALIGN_LEFT)
                    
                    -- Difficulty indicator
                    local indicatorColor = ColorAlpha(diff.color, cardAlpha)
                    draw.RoundedBox(4, cardX + w - 40, 15, 20, 50, indicatorColor)
                end
            end
            
            card.DoClick = function()
                -- Update selection with animation
                for j, otherCard in pairs(self.difficultyCards) do
                    otherCard.selected = false
                end
                card.selected = true
                selectedDifficulty = i
                
                -- Play enhanced click sound
                surface.PlaySound("ui/buttonclickrelease.wav")
                
                -- Screen shake effect
                self:DoShake()
            end
            
            self.difficultyCards[i] = card
        end
    end

    function PANEL:CreateGraphVisualization()
        self.graphPanel = vgui.Create("DPanel", self.contentArea)
        self.graphPanel:SetPos(360, 10)
        self.graphPanel:SetSize(320, 360)
        self.graphPanel.Paint = function(s, w, h)
            local graphDelay = self.graphAnimDelay
            local animTime = math.max(0, math.min((CurTime() - self.animStartTime - graphDelay) / 1.0, 1))
            local graphEase = EaseInOutCubic(animTime)
            
            if animTime <= 0 then return end
            
            -- Graph background
            local bgAlpha = animTime * 100
            draw.RoundedBox(8, 0, 0, w, h, Color(20, 25, 35, bgAlpha))
            draw.RoundedBox(8, 0, 0, w, h, Color(100, 150, 255, bgAlpha * 0.1))
            
            -- Graph title
            draw.SimpleText("Difficulty Comparison", "DermaDefaultBold", w/2, 15, 
                Color(255, 255, 255, animTime * 255), TEXT_ALIGN_CENTER)
            
            -- Draw bar chart instead of radar chart
            self:DrawBarChart(s, w, h, animTime, graphEase)
        end
    end

    function PANEL:DrawBarChart(panel, w, h, animTime, easeValue)
        local startY = 50
        local chartHeight = h - 80
        local barWidth = 60
        local spacing = 10
        local startX = 20
        
        local selectedDiff = difficultyLevels[selectedDifficulty]
        if not selectedDiff then return end
        
        local categories = {
            {name = "Move Tolerance", value = selectedDiff.moveTolerance, max = 50, color = Color(255, 100, 100)},
            {name = "Red Min", value = selectedDiff.redLightMin, max = 10, color = Color(255, 150, 100)},
            {name = "Red Max", value = selectedDiff.redLightMax, max = 10, color = Color(255, 200, 100)},
            {name = "Green Max", value = selectedDiff.greenLightMax, max = 10, color = Color(100, 255, 100)}
        }
        
        for i, cat in ipairs(categories) do
            local x = startX + (i-1) * (barWidth + spacing)
            local normalizedValue = cat.value / cat.max
            local barHeight = normalizedValue * chartHeight * easeValue
            local barY = startY + chartHeight - barHeight
            
            -- Bar background
            draw.RoundedBox(4, x, startY, barWidth, chartHeight, Color(50, 50, 70, animTime * 100))
            
            -- Animated bar fill
            local barColor = ColorAlpha(cat.color, animTime * 200)
            draw.RoundedBox(4, x, barY, barWidth, barHeight, barColor)
            
            -- Bar border
            surface.SetDrawColor(ColorAlpha(cat.color, animTime * 255))
            surface.DrawOutlinedRect(x, barY, barWidth, barHeight, 2)
            
            -- Value text
            draw.SimpleText(tostring(cat.value), "DermaDefaultBold", x + barWidth/2, barY - 15, 
                Color(255, 255, 255, animTime * 255), TEXT_ALIGN_CENTER)
            
            -- Category label
            draw.SimpleText(cat.name, "DermaDefault", x + barWidth/2, startY + chartHeight + 10, 
                Color(200, 200, 200, animTime * 255), TEXT_ALIGN_CENTER)
        end
        
        -- Draw comparison with other difficulties
        for j, otherDiff in ipairs(difficultyLevels) do
            if j ~= selectedDifficulty then
                for i, cat in ipairs(categories) do
                    local x = startX + (i-1) * (barWidth + spacing)
                    local otherValue = 0
                    
                    if i == 1 then otherValue = otherDiff.moveTolerance
                    elseif i == 2 then otherValue = otherDiff.redLightMin
                    elseif i == 3 then otherValue = otherDiff.redLightMax
                    elseif i == 4 then otherValue = otherDiff.greenLightMax
                    end
                    
                    local normalizedValue = otherValue / cat.max
                    local lineY = startY + chartHeight - (normalizedValue * chartHeight * easeValue)
                    
                    -- Draw comparison line
                    surface.SetDrawColor(ColorAlpha(otherDiff.color, animTime * 100))
                    surface.DrawLine(x, lineY, x + barWidth, lineY)
                end
            end
        end
    end

    function PANEL:CreateStartButton()
        self.startButton = vgui.Create("DButton", self.container)
        self.startButton:SetSize(300, 60)
        self.startButton:SetPos(250, 520)
        self.startButton:SetText("")
        
        self.startButton.pulseAnim = 0
        self.startButton.hoverScale = 1
        
        self.startButton.Paint = function(s, w, h)
            local buttonDelay = self.buttonAnimDelay
            local animTime = math.max(0, math.min((CurTime() - self.animStartTime - buttonDelay) / 0.8, 1))
            local buttonEase = EaseOutBounce(animTime)
            
            if animTime <= 0 then return end
            
            -- Hover scale animation
            local targetScale = s:IsHovered() and 1.05 or 1
            s.hoverScale = Lerp(FrameTime() * 8, s.hoverScale, targetScale)
            
            -- Pulse animation
            s.pulseAnim = s.pulseAnim + FrameTime() * 2
            local pulse = math.sin(s.pulseAnim) * 0.1 + 0.9
            
            -- Scale and center the button
            local scale = buttonEase * s.hoverScale
            local scaledW, scaledH = w * scale, h * scale
            local offsetX, offsetY = (w - scaledW) / 2, (h - scaledH) / 2
            
            -- Glow effect
            for i = 1, 5 do
                local glowSize = i * 3
                local glowAlpha = (animTime * 30) / i
                draw.RoundedBox(15 + glowSize, offsetX - glowSize, offsetY - glowSize, 
                    scaledW + glowSize*2, scaledH + glowSize*2, Color(0, 255, 150, glowAlpha))
            end
            
            -- Main button
            local buttonColor = Color(0, 200 * pulse, 100, animTime * 220)
            draw.RoundedBox(15, offsetX, offsetY, scaledW, scaledH, buttonColor)
            
            -- Button border
            local borderColor = Color(0, 255, 150, animTime * 255)
            surface.SetDrawColor(borderColor)
            surface.DrawOutlinedRect(offsetX, offsetY, scaledW, scaledH, 3)
            
            -- Button text with animation
            local textAlpha = animTime * 255
            draw.SimpleText("START EVENT", "DermaLarge", w/2 + 2, h/2 + 2, 
                Color(0, 0, 0, textAlpha * 0.5), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("START EVENT", "DermaLarge", w/2, h/2, 
                Color(255, 255, 255, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        
        self.startButton.DoClick = function()
            -- Send selected difficulty to server
            net.Start("RLGL_StartEvent")
            net.WriteInt(selectedDifficulty, 8)
            net.SendToServer()
            
            -- Enhanced sound
            surface.PlaySound("buttons/button14.wav")
            
            -- Dramatic exit animation
            self:FadeOutDramatic()
        end
    end

    function PANEL:PaintBackground(w, h)
        -- Animated gradient background
        local time = CurTime() * 0.3
        local r1, g1, b1 = 15 + math.sin(time) * 10, 20 + math.cos(time) * 10, 35 + math.sin(time * 0.7) * 15
        local r2, g2, b2 = 25 + math.cos(time * 0.8) * 10, 15 + math.sin(time * 1.2) * 10, 45 + math.cos(time) * 20
        
        -- Gradient effect (simplified)
        for i = 0, h, 4 do
            local progress = i / h
            local r = Lerp(progress, r1, r2)
            local g = Lerp(progress, g1, g2)
            local b = Lerp(progress, b1, b2)
            surface.SetDrawColor(r, g, b, 255)
            surface.DrawRect(0, i, w, 4)
        end
        
        -- Update and draw particles
        for _, particle in ipairs(self.particles) do
            particle.x = particle.x + particle.vx * FrameTime()
            particle.y = particle.y + particle.vy * FrameTime()
            
            -- Wrap around screen
            if particle.x < 0 then particle.x = w end
            if particle.x > w then particle.x = 0 end
            if particle.y < 0 then particle.y = h end
            if particle.y > h then particle.y = 0 end
            
            -- Draw particle
            surface.SetDrawColor(150, 200, 255, particle.alpha)
            surface.DrawRect(particle.x, particle.y, particle.size, particle.size)
        end
    end

    function PANEL:DoShake()
        local originalX, originalY = self:GetPos()
        local shakeIntensity = 5
        local shakeDuration = 0.2
        local startTime = CurTime()
        
        local function shakeThink()
            local elapsed = CurTime() - startTime
            if elapsed < shakeDuration then
                local progress = elapsed / shakeDuration
                local intensity = shakeIntensity * (1 - progress)
                local offsetX = math.random(-intensity, intensity)
                local offsetY = math.random(-intensity, intensity)
                self:SetPos(originalX + offsetX, originalY + offsetY)
                timer.Simple(0.01, shakeThink)
            else
                self:SetPos(originalX, originalY)
            end
        end
        shakeThink()
    end

    function PANEL:FadeOutDramatic()
        -- Scale down while fading
        local startTime = CurTime()
        local duration = 0.8
        
        self:AlphaTo(0, duration, 0)
        
        local function scaleThink()
            local elapsed = CurTime() - startTime
            if elapsed < duration then
                local progress = elapsed / duration
                local scale = 1 - EaseInOutCubic(progress) * 0.3
                -- Note: GMod doesn't have built-in scaling, so this is a visual effect only
                timer.Simple(0.01, scaleThink)
            else
                self:Remove()
            end
        end
        scaleThink()
    end

    vgui.Register("RLGL_DifficultyUI", PANEL, "DFrame")

    -- Open UI command
    net.Receive("RLGL_OpenDifficultyUI", function()
        if IsValid(LocalPlayer().rlglUI) then
            LocalPlayer().rlglUI:Remove()
        end
        
        local frame = vgui.Create("RLGL_DifficultyUI")
        frame:MakePopup()
        LocalPlayer().rlglUI = frame
    end)
end
