local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local StarterGui = game:GetService("StarterGui")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = workspace.CurrentCamera

-- [[ CACHE ORIGINAL SKYBOX ]] --
local OriginalSkyBackup = nil
pcall(function()
    local existSky = Lighting:FindFirstChildOfClass("Sky")
    if existSky then OriginalSkyBackup = existSky:Clone() end
end)

-- [[ SETTINGS & CONFIG ]] --
local ConfigFolder = "SharkConfigs"
local ConfigFile = ConfigFolder .. "/Default.json"

local Settings = {
    -- Combat
    Aimbot = false,
    AimbotKey = Enum.UserInputType.MouseButton2,
    IsAiming = false,
    AimPart = "Head", 
    TeamCheck = false,
    WallCheck = false,
    ShowFOVCircle = true,
    FOVCircleSize = 150,
    TriggerBot = false,
    TargetPrediction = false,
    AutoShoot = false,
    
    -- Visuals
    ESP = false,
    ESPColor = Color3.fromRGB(0, 255, 150),
    HitboxExpander = false,
    HitboxSize = 5,
    HitboxColor = Color3.fromRGB(255, 0, 50),
    Tracers = false,
    ESPNames = false,
    
    -- Player Movement
    WalkSpeed = 16,
    JumpPower = 50,
    FOV = 70,
    InfJump = false,
    Noclip = false,
    Spinbot = false,
    LowGravity = false, 
    AutoHeal = false,
    
    -- World
    Fullbright = false,
    NoShadows = false,
    RemoveFog = false,
    BlackSky = false,
    
    -- Utility & Settings
    AntiAFK = false,
    Watermark = true,
    RainbowUI = false,
    UIWidth = 650,
    UIHeight = 450,
    UIAnimation = "Fade",
    UIBind = Enum.KeyCode.RightShift
}

if not isfolder(ConfigFolder) then makefolder(ConfigFolder) end

local function SaveConfig()
    local saveTable = {}
    for k, v in pairs(Settings) do
        if typeof(v) == "Color3" then saveTable[k] = {v.R, v.G, v.B}
        elseif typeof(v) == "EnumItem" then saveTable[k] = v.Name
        else saveTable[k] = v end
    end
    pcall(function() writefile(ConfigFile, HttpService:JSONEncode(saveTable)) end)
end

local function LoadConfig()
    if isfile(ConfigFile) then
        local status, decoded = pcall(function() return HttpService:JSONDecode(readfile(ConfigFile)) end)
        if status then
            for k, v in pairs(decoded) do
                if type(v) == "table" and #v == 3 then Settings[k] = Color3.new(v[1], v[2], v[3])
                elseif k == "AimbotKey" or k == "UIBind" then 
                    pcall(function() Settings[k] = Enum.UserInputType[v] or Enum.KeyCode[v] end)
                else Settings[k] = v end
            end
        end
    end
end

LoadConfig()

local function GetImageLink(input)
    local id = input:match("%d+")
    if id then return "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" end
    return input
end

local function GetSkyboxLink(input)
    local id = input:match("%d+")
    if id then return "rbxassetid://" .. id end
    return input
end

-- [[ DRAWING API: FOV CIRCLE ]] --
local FOVCircle = nil
pcall(function()
    FOVCircle = Drawing.new("Circle")
    FOVCircle.Visible = false
    FOVCircle.Color = Color3.fromRGB(255, 255, 255)
    FOVCircle.Thickness = 1.5
    FOVCircle.Transparency = 1
    FOVCircle.NumSides = 64
    FOVCircle.Radius = Settings.FOVCircleSize
    FOVCircle.Filled = false
end)

-- [[ SHARK HD UI ENGINE ]] --
local SharkGui = Instance.new("ScreenGui")
SharkGui.Name = "SharkHub_Ultra_Pro"
SharkGui.ResetOnSpawn = false
if syn then syn.protect_gui(SharkGui) end
SharkGui.Parent = CoreGui

local PopSound = Instance.new("Sound", CoreGui)
PopSound.SoundId = "rbxassetid://689508666"
PopSound.Volume = 1

local Main = Instance.new("Frame", SharkGui)
Main.Size = UDim2.new(0, Settings.UIWidth, 0, Settings.UIHeight)
Main.Position = UDim2.new(0.5, -Settings.UIWidth/2, 0.5, 600) 
Main.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Visible = false -- Hidden initially for welcome prompt
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local MainGradient = Instance.new("UIGradient", Main)
MainGradient.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 22, 26)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 10, 12))
}
MainGradient.Rotation = 45

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Color3.fromRGB(45, 45, 55)
MainStroke.Thickness = 1.5

-- Drop Shadow Engine
local Shadow = Instance.new("ImageLabel", Main)
Shadow.Name = "Shadow"
Shadow.AnchorPoint = Vector2.new(0.5, 0.5)
Shadow.Position = UDim2.new(0.5, 0, 0.5, 0)
Shadow.Size = UDim2.new(1, 40, 1, 40)
Shadow.BackgroundTransparency = 1
Shadow.Image = "rbxassetid://1316045217"
Shadow.ImageColor3 = Color3.new(0, 0, 0)
Shadow.ImageTransparency = 0.5
Shadow.ZIndex = -1
Shadow.SliceCenter = Rect.new(10, 10, 118, 118)

-- UI Animation Logic
local function PlayOpenAnim()
    Main.Visible = true
    PopSound:Play()
    local targetSize = UDim2.new(0, Settings.UIWidth, 0, Settings.UIHeight)
    local targetPos = UDim2.new(0.5, -Settings.UIWidth/2, 0.5, -Settings.UIHeight/2)
    
    if Settings.UIAnimation == "Fade" then
        Main.Position = targetPos
        Main.BackgroundTransparency = 1
        TweenService:Create(Main, TweenInfo.new(0.5), {BackgroundTransparency = 0}):Play()
    elseif Settings.UIAnimation == "Bounce" then
        Main.Size = UDim2.new(0,0,0,0); Main.Position = UDim2.new(0.5,0,0.5,0)
        TweenService:Create(Main, TweenInfo.new(0.7, Enum.EasingStyle.Bounce), {Size = targetSize, Position = targetPos}):Play()
    elseif Settings.UIAnimation == "Zoom" then
        Main.Size = UDim2.new(0, Settings.UIWidth*1.3, 0, Settings.UIHeight*1.3)
        Main.Position = UDim2.new(0.5, -(Settings.UIWidth*1.3)/2, 0.5, -(Settings.UIHeight*1.3)/2)
        Main.BackgroundTransparency = 1
        TweenService:Create(Main, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = targetSize, Position = targetPos, BackgroundTransparency = 0}):Play()
    elseif Settings.UIAnimation == "Drop" then
        Main.Size = targetSize; Main.Position = UDim2.new(0.5, -Settings.UIWidth/2, -0.5, 0)
        TweenService:Create(Main, TweenInfo.new(0.7, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {Position = targetPos}):Play()
    elseif Settings.UIAnimation == "Spin" then
        Main.Size = UDim2.new(0,0,0,0); Main.Position = UDim2.new(0.5,0,0.5,0); Main.Rotation = 180
        TweenService:Create(Main, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = targetSize, Position = targetPos, Rotation = 0}):Play()
    elseif Settings.UIAnimation == "Elastic" then
        Main.Size = UDim2.new(0,0,0,0); Main.Position = UDim2.new(0.5,0,0.5,0)
        TweenService:Create(Main, TweenInfo.new(0.9, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {Size = targetSize, Position = targetPos}):Play()
    elseif Settings.UIAnimation == "Fold" then
        Main.Size = UDim2.new(0, Settings.UIWidth, 0, 0); Main.Position = UDim2.new(0.5, -Settings.UIWidth/2, 0.5, 0)
        TweenService:Create(Main, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = targetSize, Position = targetPos}):Play()
    elseif Settings.UIAnimation == "Slam" then
        Main.Size = UDim2.new(0, Settings.UIWidth*2, 0, Settings.UIHeight*2); Main.Position = UDim2.new(0.5, -Settings.UIWidth, 0.5, -Settings.UIHeight)
        Main.BackgroundTransparency = 1
        TweenService:Create(Main, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {Size = targetSize, Position = targetPos, BackgroundTransparency = 0}):Play()
    elseif Settings.UIAnimation == "Shrink" then
        Main.Size = UDim2.new(0, Settings.UIWidth*1.5, 0, Settings.UIHeight*1.5); Main.Position = UDim2.new(0.5, -(Settings.UIWidth*1.5)/2, 0.5, -(Settings.UIHeight*1.5)/2)
        TweenService:Create(Main, TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = targetSize, Position = targetPos}):Play()
    else 
        Main.Size = targetSize; Main.Position = UDim2.new(0.5, -Settings.UIWidth/2, 0.5, 600)
        TweenService:Create(Main, TweenInfo.new(0.7, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Position = targetPos}):Play()
    end
end

-- [[ WELCOME PROMPT ]] --
local WelcomeOverlay = Instance.new("Frame", SharkGui)
WelcomeOverlay.Size = UDim2.new(1, 0, 1, 0)
WelcomeOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
WelcomeOverlay.BackgroundTransparency = 0.4
WelcomeOverlay.ZIndex = 200

local WelcomeBox = Instance.new("Frame", WelcomeOverlay)
WelcomeBox.Size = UDim2.new(0, 0, 0, 0)
WelcomeBox.AnchorPoint = Vector2.new(0.5, 0.5)
WelcomeBox.Position = UDim2.new(0.5, 0, 0.5, 0)
WelcomeBox.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
WelcomeBox.ClipsDescendants = true
Instance.new("UICorner", WelcomeBox).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", WelcomeBox).Color = Color3.fromRGB(0, 255, 150)

local WelcomeTxt = Instance.new("TextLabel", WelcomeBox)
WelcomeTxt.Size = UDim2.new(1, -40, 0.5, 0)
WelcomeTxt.Position = UDim2.new(0, 20, 0, 15)
WelcomeTxt.Text = "Welcome to shark UI! keyless and free by ai, have fun!"
WelcomeTxt.Font = Enum.Font.GothamMedium
WelcomeTxt.TextColor3 = Color3.new(1, 1, 1)
WelcomeTxt.TextWrapped = true
WelcomeTxt.BackgroundTransparency = 1
WelcomeTxt.TextSize = 18

local WelcomeBtn = Instance.new("TextButton", WelcomeBox)
WelcomeBtn.Size = UDim2.new(0.5, 0, 0, 45)
WelcomeBtn.Position = UDim2.new(0.25, 0, 0.6, 0)
WelcomeBtn.BackgroundColor3 = Color3.fromRGB(40, 180, 60)
WelcomeBtn.Text = "Lets go!"
WelcomeBtn.Font = Enum.Font.GothamBlack
WelcomeBtn.TextColor3 = Color3.new(1, 1, 1)
WelcomeBtn.TextSize = 18
Instance.new("UICorner", WelcomeBtn).CornerRadius = UDim.new(0, 8)

TweenService:Create(WelcomeBox, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {Size = UDim2.new(0, 350, 0, 160)}):Play()

WelcomeBtn.MouseButton1Click:Connect(function()
    TweenService:Create(WelcomeBox, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Size = UDim2.new(0, 0, 0, 0)}):Play()
    local fade = TweenService:Create(WelcomeOverlay, TweenInfo.new(0.3), {BackgroundTransparency = 1})
    fade:Play()
    fade.Completed:Wait()
    WelcomeOverlay:Destroy()
    PlayOpenAnim()
end)

-- UI BIND LISTENER
UserInputService.InputBegan:Connect(function(input, gpe)
    if not gpe and input.KeyCode == Settings.UIBind then
        if Main.Visible then Main.Visible = false else PlayOpenAnim() end
    end
end)

-- Smooth Dragging Algorithm
local dragging, dragInput, dragStart, startPos
Main.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and input.Position.Y < Main.AbsolutePosition.Y + 50 then
        dragging = true; dragStart = input.Position; startPos = Main.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
Main.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end end)
UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end end)

local function CreateRipple(parent)
    local ripple = Instance.new("Frame", parent)
    ripple.BackgroundColor3 = Color3.new(1, 1, 1)
    ripple.BackgroundTransparency = 0.6
    ripple.BorderSizePixel = 0
    ripple.AnchorPoint = Vector2.new(0.5, 0.5)
    ripple.Position = UDim2.new(0.5, 0, 0.5, 0)
    Instance.new("UICorner", ripple).CornerRadius = UDim.new(1, 0)
    local maxSize = math.max(parent.AbsoluteSize.X, parent.AbsoluteSize.Y) * 1.5
    ripple.Size = UDim2.new(0, 0, 0, 0)
    TweenService:Create(ripple, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, maxSize, 0, maxSize), BackgroundTransparency = 1}):Play()
    task.delay(0.4, function() ripple:Destroy() end)
end

local function AddHoverAnimation(obj, baseColor, hoverColor)
    obj.MouseEnter:Connect(function() TweenService:Create(obj, TweenInfo.new(0.2), {BackgroundColor3 = hoverColor}):Play() end)
    obj.MouseLeave:Connect(function() TweenService:Create(obj, TweenInfo.new(0.2), {BackgroundColor3 = baseColor}):Play() end)
end

-- [[ SIDEBAR & TABS ]] --
local Sidebar = Instance.new("Frame", Main)
Sidebar.Size = UDim2.new(0, 160, 1, 0)
Sidebar.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
Sidebar.BackgroundTransparency = 0.3
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 12)
local SideStroke = Instance.new("UIStroke", Sidebar)
SideStroke.Color = Color3.fromRGB(40, 40, 50)

local Title = Instance.new("TextLabel", Sidebar)
Title.Size = UDim2.new(1, 0, 0, 70)
Title.Text = "SHARK"
Title.Font = Enum.Font.GothamBlack
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 28
Title.BackgroundTransparency = 1
local TitleGradient = Instance.new("UIGradient", Title)
TitleGradient.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 150, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 200))}

-- Premium Avatar Card
local ProfileCard = Instance.new("Frame", Sidebar)
ProfileCard.Size = UDim2.new(1, -20, 0, 55)
ProfileCard.Position = UDim2.new(0, 10, 1, -65)
ProfileCard.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
Instance.new("UICorner", ProfileCard).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", ProfileCard).Color = Color3.fromRGB(40, 40, 50)

local ProfAvatar = Instance.new("ImageLabel", ProfileCard)
ProfAvatar.Size = UDim2.new(0, 36, 0, 36)
ProfAvatar.Position = UDim2.new(0, 8, 0.5, -18)
ProfAvatar.BackgroundTransparency = 1
Instance.new("UICorner", ProfAvatar).CornerRadius = UDim.new(1, 0)
pcall(function() ProfAvatar.Image = Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48) end)

local ProfName = Instance.new("TextLabel", ProfileCard)
ProfName.Size = UDim2.new(1, -55, 0.5, 0)
ProfName.Position = UDim2.new(0, 50, 0, 8)
ProfName.Text = LocalPlayer.DisplayName
ProfName.Font = Enum.Font.GothamBold
ProfName.TextColor3 = Color3.new(1,1,1)
ProfName.TextSize = 13
ProfName.BackgroundTransparency = 1
ProfName.TextXAlignment = Enum.TextXAlignment.Left

local ProfUser = Instance.new("TextLabel", ProfileCard)
ProfUser.Size = UDim2.new(1, -55, 0.5, 0)
ProfUser.Position = UDim2.new(0, 50, 0.5, -2)
ProfUser.Text = "@" .. LocalPlayer.Name
ProfUser.Font = Enum.Font.Gotham
ProfUser.TextColor3 = Color3.new(0.6,0.6,0.6)
ProfUser.TextSize = 11
ProfUser.BackgroundTransparency = 1
ProfUser.TextXAlignment = Enum.TextXAlignment.Left

local TabContainer = Instance.new("Frame", Main)
TabContainer.Size = UDim2.new(1, -175, 1, -20)
TabContainer.Position = UDim2.new(0, 165, 0, 10)
TabContainer.BackgroundTransparency = 1

local Tabs = {}
local function CreateTab(name, pos)
    local btn = Instance.new("TextButton", Sidebar)
    btn.Size = UDim2.new(0.85, 0, 0, 40)
    btn.Position = UDim2.new(0.075, 0, 0, pos)
    btn.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    btn.Text = name
    btn.Font = Enum.Font.GothamMedium
    btn.TextColor3 = Color3.new(0.6, 0.6, 0.6)
    btn.TextSize = 15
    btn.ClipsDescendants = true
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    
    local btnStroke = Instance.new("UIStroke", btn)
    btnStroke.Color = Color3.fromRGB(40, 40, 45)
    
    AddHoverAnimation(btn, Color3.fromRGB(25, 25, 30), Color3.fromRGB(35, 35, 45))

    local scroll = Instance.new("ScrollingFrame", TabContainer)
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = Color3.fromRGB(0, 150, 255)
    scroll.Visible = false
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.BorderSizePixel = 0
    local layout = Instance.new("UIListLayout", scroll)
    layout.Padding = UDim.new(0, 12)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0,0,0, layout.AbsoluteContentSize.Y + 20)
    end)
    
    Tabs[name] = {Btn = btn, Scroll = scroll, Stroke = btnStroke}
    
    btn.MouseButton1Click:Connect(function()
        CreateRipple(btn)
        for tName, data in pairs(Tabs) do
            if tName == name then
                if not data.Scroll.Visible then
                    data.Scroll.Visible = true
                    data.Scroll.Position = UDim2.new(0, 40, 0, 0)
                    TweenService:Create(data.Scroll, TweenInfo.new(0.35, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
                end
            else
                data.Scroll.Visible = false
            end
            
            TweenService:Create(data.Btn, TweenInfo.new(0.2), {
                BackgroundColor3 = (tName == name) and Color3.fromRGB(0, 150, 255) or Color3.fromRGB(25, 25, 30),
                TextColor3 = (tName == name) and Color3.new(1, 1, 1) or Color3.new(0.6, 0.6, 0.6)
            }):Play()
            data.Stroke.Color = (tName == name) and Color3.fromRGB(0, 200, 255) or Color3.fromRGB(40, 40, 45)
        end
    end)
    return scroll
end

local CombatTab = CreateTab("Combat", 80)
local VisualsTab = CreateTab("Visuals", 130)
local PlayerTab = CreateTab("Player", 180)
local WorldTab = CreateTab("World", 230)
local ScriptsTab = CreateTab("Scripts", 280)
local SettingsTab = CreateTab("Settings", 330)

Tabs["Combat"].Scroll.Visible = true
Tabs["Combat"].Btn.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
Tabs["Combat"].Btn.TextColor3 = Color3.new(1,1,1)
Tabs["Combat"].Stroke.Color = Color3.fromRGB(0, 200, 255)

-- [[ CONFIRMATION PROMPT UI ]] --
local PromptOverlay = Instance.new("Frame", SharkGui)
PromptOverlay.Size = UDim2.new(1, 0, 1, 0)
PromptOverlay.BackgroundColor3 = Color3.new(0,0,0)
PromptOverlay.BackgroundTransparency = 0.6
PromptOverlay.Visible = false
PromptOverlay.ZIndex = 100

local PromptBox = Instance.new("Frame", PromptOverlay)
PromptBox.Size = UDim2.new(0, 380, 0, 160)
PromptBox.AnchorPoint = Vector2.new(0.5, 0.5)
PromptBox.Position = UDim2.new(0.5, 0, 0.5, 0)
PromptBox.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
Instance.new("UICorner", PromptBox).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", PromptBox).Color = Color3.fromRGB(0, 150, 255)

local PromptTxt = Instance.new("TextLabel", PromptBox)
PromptTxt.Size = UDim2.new(1, -30, 0.5, 0); PromptTxt.Position = UDim2.new(0, 15, 0, 15)
PromptTxt.Text = "Applying this animation will restart your ui, do you wish to continue?"
PromptTxt.Font = Enum.Font.GothamMedium; PromptTxt.TextColor3 = Color3.new(1,1,1)
PromptTxt.TextWrapped = true; PromptTxt.BackgroundTransparency = 1; PromptTxt.TextSize = 18

local PromptYes = Instance.new("TextButton", PromptBox)
PromptYes.Size = UDim2.new(0.4, 0, 0, 40); PromptYes.Position = UDim2.new(0.06, 0, 0.65, 0)
PromptYes.BackgroundColor3 = Color3.fromRGB(40, 180, 60); PromptYes.Text = "Yes"; PromptYes.Font = Enum.Font.GothamBlack; PromptYes.TextColor3 = Color3.new(1,1,1); PromptYes.TextSize = 18
Instance.new("UICorner", PromptYes).CornerRadius = UDim.new(0, 8)

local PromptNo = Instance.new("TextButton", PromptBox)
PromptNo.Size = UDim2.new(0.4, 0, 0, 40); PromptNo.Position = UDim2.new(0.54, 0, 0.65, 0)
PromptNo.BackgroundColor3 = Color3.fromRGB(200, 50, 50); PromptNo.Text = "No"; PromptNo.Font = Enum.Font.GothamBlack; PromptNo.TextColor3 = Color3.new(1,1,1); PromptNo.TextSize = 18
Instance.new("UICorner", PromptNo).CornerRadius = UDim.new(0, 8)

local function ShowPrompt(callback)
    PromptOverlay.Visible = true
    PromptBox.Size = UDim2.new(0, 0, 0, 0)
    TweenService:Create(PromptBox, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 380, 0, 160)}):Play()
    
    local cYes, cNo
    cYes = PromptYes.MouseButton1Click:Connect(function() cYes:Disconnect(); cNo:Disconnect(); PromptOverlay.Visible = false; callback(true) end)
    cNo = PromptNo.MouseButton1Click:Connect(function() cYes:Disconnect(); cNo:Disconnect(); PromptOverlay.Visible = false; callback(false) end)
end

-- [[ UI BUILDER FUNCTIONS ]] --
local ColorsList = {
    ["Red"] = Color3.fromRGB(255,50,50), ["Blue"] = Color3.fromRGB(0,150,255),
    ["Green"] = Color3.fromRGB(50,255,50), ["Pink"] = Color3.fromRGB(255,100,200),
    ["White"] = Color3.fromRGB(255,255,255), ["Yellow"] = Color3.fromRGB(255,255,50),
    ["Purple"] = Color3.fromRGB(150, 0, 255), ["Cyan"] = Color3.fromRGB(0, 255, 255),
    ["Orange"] = Color3.fromRGB(255, 125, 0), ["Black"] = Color3.fromRGB(0, 0, 0),
    ["Magenta"] = Color3.fromRGB(255, 0, 255), ["Lime"] = Color3.fromRGB(180, 255, 50)
}

local function CreateToggleWithColor(name, parent, settingKey, colorKey)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    Instance.new("UIStroke", frame).Color = Color3.fromRGB(35, 35, 40)

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(0.5, 0, 1, 0)
    label.Position = UDim2.new(0.05, 0, 0, 0)
    label.Text = name
    label.Font = Enum.Font.GothamMedium
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.TextSize = 15
    label.BackgroundTransparency = 1
    label.TextXAlignment = Enum.TextXAlignment.Left

    local toggle = Instance.new("TextButton", frame)
    toggle.Size = UDim2.new(0, 60, 0, 30)
    toggle.Position = UDim2.new(1, -75, 0.5, -15)
    toggle.BackgroundColor3 = Settings[settingKey] and Color3.fromRGB(0, 180, 100) or Color3.fromRGB(40, 40, 45)
    toggle.Text = Settings[settingKey] and "ON" or "OFF"
    toggle.Font = Enum.Font.GothamBold
    toggle.TextColor3 = Color3.new(1, 1, 1)
    toggle.ClipsDescendants = true
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 6)

    toggle.MouseButton1Click:Connect(function()
        CreateRipple(toggle)
        Settings[settingKey] = not Settings[settingKey]
        toggle.Text = Settings[settingKey] and "ON" or "OFF"
        TweenService:Create(toggle, TweenInfo.new(0.2), {BackgroundColor3 = Settings[settingKey] and Color3.fromRGB(0, 180, 100) or Color3.fromRGB(40, 40, 45)}):Play()
    end)

    if colorKey then
        local colorBtn = Instance.new("TextButton", frame)
        colorBtn.Size = UDim2.new(0, 24, 0, 24)
        colorBtn.Position = UDim2.new(1, -115, 0.5, -12)
        colorBtn.BackgroundColor3 = Settings[colorKey]
        colorBtn.Text = ""
        Instance.new("UICorner", colorBtn).CornerRadius = UDim.new(1, 0)
        Instance.new("UIStroke", colorBtn).Color = Color3.fromRGB(255, 255, 255)

        local popup = Instance.new("ScrollingFrame", colorBtn)
        popup.Size = UDim2.new(0, 80, 0, 130)
        popup.Position = UDim2.new(0, -30, 1, 10)
        popup.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
        popup.Visible = false
        popup.ZIndex = 15
        popup.ScrollBarThickness = 2
        Instance.new("UICorner", popup).CornerRadius = UDim.new(0,6)
        Instance.new("UIStroke", popup).Color = Color3.fromRGB(50,50,60)
        local pl = Instance.new("UIListLayout", popup)
        
        for _, cVal in pairs(ColorsList) do
            local cSelect = Instance.new("TextButton", popup)
            cSelect.Size = UDim2.new(1, 0, 0, 21)
            cSelect.BackgroundColor3 = cVal
            cSelect.Text = ""
            cSelect.ZIndex = 16
            cSelect.MouseButton1Click:Connect(function()
                Settings[colorKey] = cVal
                colorBtn.BackgroundColor3 = cVal
                popup.Visible = false
            end)
        end
        pl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            popup.CanvasSize = UDim2.new(0,0,0, pl.AbsoluteContentSize.Y)
        end)
        colorBtn.MouseButton1Click:Connect(function() popup.Visible = not popup.Visible end)
    end
end

local function CreateToggle(name, parent, settingKey)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    Instance.new("UIStroke", frame).Color = Color3.fromRGB(35, 35, 40)

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(0.6, 0, 1, 0)
    label.Position = UDim2.new(0.05, 0, 0, 0)
    label.Text = name
    label.Font = Enum.Font.GothamMedium
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.TextSize = 15
    label.BackgroundTransparency = 1
    label.TextXAlignment = Enum.TextXAlignment.Left

    local toggle = Instance.new("TextButton", frame)
    toggle.Size = UDim2.new(0, 60, 0, 30)
    toggle.Position = UDim2.new(1, -75, 0.5, -15)
    toggle.BackgroundColor3 = Settings[settingKey] and Color3.fromRGB(0, 180, 100) or Color3.fromRGB(40, 40, 45)
    toggle.Text = Settings[settingKey] and "ON" or "OFF"
    toggle.Font = Enum.Font.GothamBold
    toggle.TextColor3 = Color3.new(1, 1, 1)
    toggle.ClipsDescendants = true
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 6)

    toggle.MouseButton1Click:Connect(function()
        CreateRipple(toggle)
        Settings[settingKey] = not Settings[settingKey]
        toggle.Text = Settings[settingKey] and "ON" or "OFF"
        TweenService:Create(toggle, TweenInfo.new(0.2), {BackgroundColor3 = Settings[settingKey] and Color3.fromRGB(0, 180, 100) or Color3.fromRGB(40, 40, 45)}):Play()
    end)
end

local function CreateInput(name, parent, settingKey)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 50)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    Instance.new("UIStroke", frame).Color = Color3.fromRGB(35, 35, 40)

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(0.6, 0, 1, 0)
    label.Position = UDim2.new(0.05, 0, 0, 0)
    label.Text = name
    label.Font = Enum.Font.GothamMedium
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.TextSize = 15
    label.BackgroundTransparency = 1
    label.TextXAlignment = Enum.TextXAlignment.Left

    local box = Instance.new("TextBox", frame)
    box.Size = UDim2.new(0, 75, 0, 30)
    box.Position = UDim2.new(1, -90, 0.5, -15)
    box.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    box.Text = tostring(Settings[settingKey])
    box.Font = Enum.Font.GothamMedium
    box.TextColor3 = Color3.new(1, 1, 1)
    box.TextSize = 14
    box.ClearTextOnFocus = false
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
    Instance.new("UIStroke", box).Color = Color3.fromRGB(50, 50, 60)

    box.FocusLost:Connect(function()
        if type(Settings[settingKey]) == "number" then
            local num = tonumber(box.Text)
            if num then Settings[settingKey] = num else box.Text = tostring(Settings[settingKey]) end
        else
            Settings[settingKey] = box.Text
        end
    end)
    return box
end

local function CreateActionBtn(name, parent, color, callback)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, -10, 0, 55)
    frame.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    
    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = color
    stroke.Thickness = 1.5

    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = name
    btn.Font = Enum.Font.GothamBlack
    btn.TextColor3 = color
    btn.TextSize = 18
    btn.ClipsDescendants = true
    
    AddHoverAnimation(frame, Color3.fromRGB(20, 20, 24), Color3.fromRGB(30, 30, 35))
    btn.MouseButton1Click:Connect(function() CreateRipple(btn); callback() end)
    return btn
end

-- [[ TAB CONTENTS ]] --

-- COMBAT TAB
CreateToggle("Universal Aimbot", CombatTab, "Aimbot")

local partFrame = Instance.new("Frame", CombatTab)
partFrame.Size = UDim2.new(1, -10, 0, 50); partFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
Instance.new("UICorner", partFrame).CornerRadius = UDim.new(0, 8)
local partLbl = Instance.new("TextLabel", partFrame)
partLbl.Size = UDim2.new(0.5, 0, 1, 0); partLbl.Position = UDim2.new(0.05, 0, 0, 0); partLbl.Text = "Aimbot Target Part"; partLbl.Font = Enum.Font.GothamBlack; partLbl.TextColor3 = Color3.new(1,1,1); partLbl.BackgroundTransparency = 1; partLbl.TextXAlignment = 0; partLbl.TextSize = 18
local partBtn = Instance.new("TextButton", partFrame)
partBtn.Size = UDim2.new(0, 110, 0, 34); partBtn.Position = UDim2.new(1, -125, 0.5, -17); partBtn.BackgroundColor3 = Color3.fromRGB(0,100,200); partBtn.Text = Settings.AimPart; partBtn.Font = Enum.Font.GothamBlack; partBtn.TextColor3 = Color3.new(1,1,1); partBtn.TextSize = 18; Instance.new("UICorner", partBtn).CornerRadius = UDim.new(0,6)
partBtn.MouseButton1Click:Connect(function() 
    Settings.AimPart = Settings.AimPart == "Head" and "HumanoidRootPart" or "Head"
    partBtn.Text = Settings.AimPart
end)

local bindFrame = Instance.new("Frame", CombatTab)
bindFrame.Size = UDim2.new(1, -10, 0, 65) 
bindFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
Instance.new("UICorner", bindFrame).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", bindFrame).Color = Color3.fromRGB(0, 150, 255)
local bindLabel = Instance.new("TextLabel", bindFrame)
bindLabel.Size = UDim2.new(0.5, 0, 1, 0); bindLabel.Position = UDim2.new(0.05, 0, 0, 0)
bindLabel.Text = "Aimbot Key"; bindLabel.Font = Enum.Font.GothamBlack; bindLabel.TextColor3 = Color3.new(1,1,1); bindLabel.BackgroundTransparency = 1; bindLabel.TextXAlignment = 0; bindLabel.TextSize = 20
local bindBtn = Instance.new("TextButton", bindFrame)
bindBtn.Size = UDim2.new(0, 120, 0, 40); bindBtn.Position = UDim2.new(1, -135, 0.5, -20); bindBtn.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
bindBtn.Text = "MB2"; bindBtn.Font = Enum.Font.GothamBlack; bindBtn.TextColor3 = Color3.new(1,1,1); bindBtn.TextSize = 18; Instance.new("UICorner", bindBtn).CornerRadius = UDim.new(0,6)

local binding = false
bindBtn.MouseButton1Click:Connect(function() binding = true; bindBtn.Text = "..." end)
UserInputService.InputBegan:Connect(function(i)
    if binding then
        Settings.AimbotKey = i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode or i.UserInputType
        bindBtn.Text = Settings.AimbotKey.Name; binding = false
    end
end)

CreateToggle("Show FOV Circle", CombatTab, "ShowFOVCircle")
CreateInput("FOV Circle Radius", CombatTab, "FOVCircleSize")
CreateToggle("Team Check", CombatTab, "TeamCheck")
CreateToggle("Wall Check", CombatTab, "WallCheck")
CreateToggle("TriggerBot (Auto-Fire on Hover)", CombatTab, "TriggerBot")
CreateToggle("Target Prediction", CombatTab, "TargetPrediction")

-- VISUALS TAB
CreateToggleWithColor("Global ESP", VisualsTab, "ESP", "ESPColor")
CreateToggle("ESP Tracers", VisualsTab, "Tracers")
CreateToggle("ESP Names", VisualsTab, "ESPNames")
CreateToggleWithColor("Hitbox Expander", VisualsTab, "HitboxExpander", "HitboxColor")
CreateInput("Hitbox Size", VisualsTab, "HitboxSize")

-- PLAYER TAB
CreateInput("WalkSpeed", PlayerTab, "WalkSpeed")
CreateInput("JumpPower", PlayerTab, "JumpPower")
CreateInput("Field of View", PlayerTab, "FOV")
CreateToggle("Infinite Jump", PlayerTab, "InfJump")
CreateToggle("Low Gravity", PlayerTab, "LowGravity")
CreateToggle("Noclip", PlayerTab, "Noclip")
CreateToggle("Spinbot", PlayerTab, "Spinbot")
CreateToggle("Auto-Heal (Visual)", PlayerTab, "AutoHeal")

-- WORLD TAB
CreateToggle("Fullbright", WorldTab, "Fullbright")
CreateToggle("No Shadows", WorldTab, "NoShadows")
CreateToggle("Remove Fog", WorldTab, "RemoveFog")
CreateToggle("Black Sky", WorldTab, "BlackSky")

-- SCRIPTS TAB 
CreateActionBtn("Dex Explorer", ScriptsTab, Color3.fromRGB(150, 0, 255), function()
    loadstring(game:HttpGet("https://github.com/FusionWTF/Dex-Explorer/releases/download/Beta/out.lua"))()
end)
CreateActionBtn("Unfair Hub", ScriptsTab, Color3.fromRGB(255, 50, 50), function()
    loadstring(game:HttpGet(('https://raw.githubusercontent.com/rbIxscriptsnet/unfair/main/rblxhub.lua'),true))()
end)
CreateActionBtn("Uhhhhhh Reanimate", ScriptsTab, Color3.fromRGB(50, 255, 50), function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/adenalinabon-pixel/Uhhhhhh-reanimate-script-from-stevetherealone/refs/heads/main/Uhhhhhh%20reanimate%20script"))()
end)
CreateActionBtn("F3X Btools", ScriptsTab, Color3.fromRGB(255, 200, 0), function()
    loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-Universal-F3X-41287"))()
end)
CreateActionBtn("RemoteSpy", ScriptsTab, Color3.fromRGB(0, 255, 255), function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/caomod2077/Script/refs/heads/main/RemoteSpy-V2.lua.txt"))()
end)
CreateActionBtn("Internal Executor", ScriptsTab, Color3.fromRGB(255, 0, 255), function()
    loadstring(game:HttpGet("https://pastebin.com/raw/8ab4GikA"))()
end)

-- SETTINGS TAB
local bindFrame2 = Instance.new("Frame", SettingsTab)
bindFrame2.Size = UDim2.new(1, -10, 0, 50) 
bindFrame2.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
Instance.new("UICorner", bindFrame2).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", bindFrame2).Color = Color3.fromRGB(45, 45, 55)
local bindLabel2 = Instance.new("TextLabel", bindFrame2)
bindLabel2.Size = UDim2.new(0.5, 0, 1, 0); bindLabel2.Position = UDim2.new(0.05, 0, 0, 0)
bindLabel2.Text = "Toggle UI Bind"; bindLabel2.Font = Enum.Font.GothamMedium; bindLabel2.TextColor3 = Color3.new(0.9,0.9,0.9); bindLabel2.BackgroundTransparency = 1; bindLabel2.TextXAlignment = 0; bindLabel2.TextSize = 15
local bindBtn2 = Instance.new("TextButton", bindFrame2)
bindBtn2.Size = UDim2.new(0, 120, 0, 30); bindBtn2.Position = UDim2.new(1, -135, 0.5, -15); bindBtn2.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
bindBtn2.Text = Settings.UIBind.Name; bindBtn2.Font = Enum.Font.GothamBold; bindBtn2.TextColor3 = Color3.new(1,1,1); bindBtn2.TextSize = 14; Instance.new("UICorner", bindBtn2).CornerRadius = UDim.new(0,6)

local binding2 = false
bindBtn2.MouseButton1Click:Connect(function() binding2 = true; bindBtn2.Text = "..." end)
UserInputService.InputBegan:Connect(function(i)
    if binding2 and i.UserInputType == Enum.UserInputType.Keyboard then
        Settings.UIBind = i.KeyCode
        bindBtn2.Text = Settings.UIBind.Name; binding2 = false
    end
end)

CreateToggle("Show Watermark", SettingsTab, "Watermark")
CreateToggle("Rainbow UI", SettingsTab, "RainbowUI")
CreateToggle("Anti-AFK", SettingsTab, "AntiAFK")

-- Add Server Hop Tool
CreateActionBtn("Server Hop", SettingsTab, Color3.fromRGB(150, 80, 200), function()
    local Http = game:GetService("HttpService")
    local TPS = game:GetService("TeleportService")
    local Api = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
    
    local success, result = pcall(function()
        return Http:JSONDecode(game:HttpGet(Api))
    end)
    if success and result and result.data then
        for _, server in pairs(result.data) do
            if server.playing < server.maxPlayers and server.id ~= game.JobId then
                TPS:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                break
            end
        end
    end
end)

-- Add Unlock FPS (999) Tool
CreateActionBtn("Unlock FPS (999)", SettingsTab, Color3.fromRGB(0, 180, 255), function()
    if setfpscap then
        setfpscap(999)
    end
end)

local AnimFrame = Instance.new("Frame", SettingsTab)
AnimFrame.Size = UDim2.new(1, -10, 0, 50); AnimFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
Instance.new("UICorner", AnimFrame).CornerRadius = UDim.new(0, 8); Instance.new("UIStroke", AnimFrame).Color = Color3.fromRGB(35, 35, 40)
local AnimLbl = Instance.new("TextLabel", AnimFrame); AnimLbl.Size = UDim2.new(0.4, 0, 1, 0); AnimLbl.Position = UDim2.new(0.05, 0, 0, 0)
AnimLbl.Text = "UI Animations ^"; AnimLbl.Font = Enum.Font.GothamMedium; AnimLbl.TextColor3 = Color3.new(0.9, 0.9, 0.9); AnimLbl.BackgroundTransparency = 1; AnimLbl.TextXAlignment = 0; AnimLbl.TextSize = 15

local AnimListBtn = Instance.new("TextButton", AnimFrame)
AnimListBtn.Size = UDim2.new(0, 100, 0, 30); AnimListBtn.Position = UDim2.new(1, -165, 0.5, -15)
AnimListBtn.BackgroundColor3 = Color3.fromRGB(15,15,18); AnimListBtn.Text = Settings.UIAnimation; AnimListBtn.Font = Enum.Font.Gotham; AnimListBtn.TextColor3 = Color3.new(1,1,1); Instance.new("UICorner", AnimListBtn).CornerRadius = UDim.new(0,6)

local AnimPopup = Instance.new("ScrollingFrame", AnimListBtn)
AnimPopup.Size = UDim2.new(1, 0, 0, 150); AnimPopup.Position = UDim2.new(0, 0, 1, 5)
AnimPopup.BackgroundColor3 = Color3.fromRGB(20, 20, 25); AnimPopup.Visible = false; AnimPopup.ZIndex = 20; AnimPopup.ScrollBarThickness = 4
Instance.new("UICorner", AnimPopup).CornerRadius = UDim.new(0, 6); Instance.new("UIStroke", AnimPopup).Color = Color3.fromRGB(50,50,60)
local alayout = Instance.new("UIListLayout", AnimPopup)
alayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    AnimPopup.CanvasSize = UDim2.new(0, 0, 0, alayout.AbsoluteContentSize.Y)
end)

local anims = {"Fade", "Slide", "Bounce", "Zoom", "Drop", "Spin", "Elastic", "Fold", "Slam", "Shrink"}
for _, v in pairs(anims) do
    local ab = Instance.new("TextButton", AnimPopup)
    ab.Size = UDim2.new(1, 0, 0, 25); ab.BackgroundColor3 = Color3.fromRGB(20, 20, 25); ab.Text = v; ab.Font = Enum.Font.Gotham; ab.TextColor3 = Color3.new(1,1,1); ab.ZIndex = 21
    ab.MouseButton1Click:Connect(function()
        AnimListBtn.Text = v
        AnimPopup.Visible = false
    end)
end

local AnimApplyBtn = Instance.new("TextButton", AnimFrame)
AnimApplyBtn.Size = UDim2.new(0, 45, 0, 30); AnimApplyBtn.Position = UDim2.new(1, -55, 0.5, -15)
AnimApplyBtn.BackgroundColor3 = Color3.fromRGB(40, 180, 60); AnimApplyBtn.Text = "SET"; AnimApplyBtn.Font = Enum.Font.GothamBlack; AnimApplyBtn.TextColor3 = Color3.new(1,1,1); Instance.new("UICorner", AnimApplyBtn).CornerRadius = UDim.new(0,6)

AnimListBtn.MouseButton1Click:Connect(function() AnimPopup.Visible = not AnimPopup.Visible end)
AnimApplyBtn.MouseButton1Click:Connect(function()
    ShowPrompt(function(yes)
        if yes then
            Settings.UIAnimation = AnimListBtn.Text
            SaveConfig()
            PlayOpenAnim() 
        end
    end)
end)

-- Resize UI
local resizeFrame = Instance.new("Frame", SettingsTab)
resizeFrame.Size = UDim2.new(1, -10, 0, 60); resizeFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26); Instance.new("UICorner", resizeFrame).CornerRadius = UDim.new(0, 8)
local rLabel = Instance.new("TextLabel", resizeFrame); rLabel.Size = UDim2.new(0.4, 0, 1, 0); rLabel.Position = UDim2.new(0.05, 0, 0, 0); rLabel.Text = "Resize UI (W / H)"; rLabel.Font = Enum.Font.GothamBlack; rLabel.TextColor3 = Color3.new(1,1,1); rLabel.BackgroundTransparency = 1; rLabel.TextXAlignment = 0; rLabel.TextSize = 22
local wBox = Instance.new("TextBox", resizeFrame); wBox.Size = UDim2.new(0, 55, 0, 34); wBox.Position = UDim2.new(1, -145, 0.5, -17); wBox.BackgroundColor3 = Color3.fromRGB(15,15,18); wBox.Text = tostring(Settings.UIWidth); wBox.TextColor3 = Color3.new(1,1,1); Instance.new("UICorner", wBox); wBox.TextSize = 14
local hBox = Instance.new("TextBox", resizeFrame); hBox.Size = UDim2.new(0, 55, 0, 34); hBox.Position = UDim2.new(1, -80, 0.5, -17); hBox.BackgroundColor3 = Color3.fromRGB(15,15,18); hBox.Text = tostring(Settings.UIHeight); hBox.TextColor3 = Color3.new(1,1,1); Instance.new("UICorner", hBox); hBox.TextSize = 14

local function applyResize()
    local w = tonumber(wBox.Text) or Settings.UIWidth
    local h = tonumber(hBox.Text) or Settings.UIHeight
    Settings.UIWidth = w; Settings.UIHeight = h
    TweenService:Create(Main, TweenInfo.new(0.3), {Size = UDim2.new(0, w, 0, h)}):Play()
end
wBox.FocusLost:Connect(applyResize); hBox.FocusLost:Connect(applyResize)

CreateActionBtn("SAVE CONFIG", SettingsTab, Color3.fromRGB(0, 200, 120), SaveConfig)
CreateActionBtn("LOAD CONFIG", SettingsTab, Color3.fromRGB(255, 180, 0), LoadConfig)

CreateActionBtn("DESTROY UI", SettingsTab, Color3.fromRGB(255, 50, 50), function() 
    SharkGui:Destroy(); 
    if FOVCircle then FOVCircle:Remove() end
    if OriginalSkyBackup then OriginalSkyBackup:Clone().Parent = Lighting end
end)


-- [[ DRAWING API: TRACERS/NAMES ]] --
local DrawingsCache = {}

local function GetDrawings(player)
    if not DrawingsCache[player] then
        local success, tracer = pcall(function() return Drawing.new("Line") end)
        local success2, nameText = pcall(function() return Drawing.new("Text") end)
        
        if success and success2 and tracer and nameText then
            tracer.Visible = false
            tracer.Thickness = 1.5
            nameText.Visible = false
            nameText.Size = 18
            nameText.Center = true
            nameText.Outline = true
            DrawingsCache[player] = {Tracer = tracer, Name = nameText}
        end
    end
    return DrawingsCache[player]
end

Players.PlayerRemoving:Connect(function(player)
    if DrawingsCache[player] then
        pcall(function() DrawingsCache[player].Tracer:Remove() end)
        pcall(function() DrawingsCache[player].Name:Remove() end)
        DrawingsCache[player] = nil
    end
end)


-- [[ DEDICATED ESP LOOP ]] --
local function addESP(player)
    if player == LocalPlayer then return end
    
    local function apply(char)
        if not char then return end
        if char:FindFirstChild("ESP_Object") then char.ESP_Object:Destroy() end
        local h = Instance.new("Highlight")
        h.Name = "ESP_Object"
        h.FillColor = Settings.ESPColor
        h.OutlineColor = Color3.new(1, 1, 1)
        h.FillTransparency = 0.5
        h.Parent = char
    end
    
    if player.Character then apply(player.Character) end
    player.CharacterAdded:Connect(apply)
end

task.spawn(function()
    while true do
        task.wait(1)
        if Settings.ESP then
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and not p.Character:FindFirstChild("ESP_Object") then
                    if not (Settings.TeamCheck and p.Team == LocalPlayer.Team) then
                        addESP(p)
                    end
                elseif p.Character and p.Character:FindFirstChild("ESP_Object") then
                    p.Character.ESP_Object.FillColor = Settings.ESPColor
                end
            end
        else
            for _, p in pairs(Players:GetPlayers()) do
                if p.Character and p.Character:FindFirstChild("ESP_Object") then
                    p.Character.ESP_Object:Destroy()
                end
            end
        end
    end
end)


-- [[ DEDICATED HITBOX EXPANDER LOOP ]] --
local function createBox(player)
    if player == LocalPlayer then return end

    local function addBox(char)
        local root = char:WaitForChild("HumanoidRootPart", 5) or char:WaitForChild("Torso", 5)
        if not root then return end
        
        if root:FindFirstChild("HitboxPart") then root.HitboxPart:Destroy() end

        local box = Instance.new("Part")
        box.Name = "HitboxPart"
        box.Size = Vector3.new(Settings.HitboxSize, Settings.HitboxSize, Settings.HitboxSize)
        box.Color = Settings.HitboxColor
        box.Transparency = 0.5
        box.CanCollide = false
        box.Anchored = false
        box.Massless = true
        box.Parent = root
        
        local weld = Instance.new("Weld")
        weld.Part0 = box
        weld.Part1 = root
        weld.C0 = CFrame.new(0, 0, 0)
        weld.Parent = box
    end

    if player.Character then addBox(player.Character) end
    player.CharacterAdded:Connect(addBox)
end

task.spawn(function()
    while true do
        task.wait(1)
        if Settings.HitboxExpander then
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local root = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Torso")
                    if root and not root:FindFirstChild("HitboxPart") then
                        createBox(p)
                    elseif root and root:FindFirstChild("HitboxPart") then
                        local hb = root.HitboxPart
                        hb.Size = Vector3.new(Settings.HitboxSize, Settings.HitboxSize, Settings.HitboxSize)
                        hb.Color = Settings.HitboxColor
                    end
                end
            end
        else
            for _, p in pairs(Players:GetPlayers()) do
                if p.Character then
                    local b = p.Character:FindFirstChild("HitboxPart", true)
                    if b then b:Destroy() end
                end
            end
        end
    end
end)


-- [[ DEDICATED MOVEMENT OVERRIDE (WALKSPEED / JUMPPOWER) ]] --
task.spawn(function()
    while true do
        task.wait()
        if Settings.WalkSpeed and type(Settings.WalkSpeed) == "number" then
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
                LocalPlayer.Character.Humanoid.WalkSpeed = Settings.WalkSpeed
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait()
        if Settings.JumpPower and type(Settings.JumpPower) == "number" then
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChild("Humanoid")
            if hum then
                hum.UseJumpPower = true 
                hum.JumpPower = Settings.JumpPower
            end
        end
    end
end)


-- [[ MASTER RENDERSTEPPED (Aimbot, FOV, Tracers) ]] --
local function GetClosest()
    local target, dist = nil, Settings.FOVCircleSize
    local currentCamera = workspace.CurrentCamera
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild(Settings.AimPart) then
            if Settings.TeamCheck and p.Team == LocalPlayer.Team then continue end
            local pos, vis = currentCamera:WorldToViewportPoint(p.Character[Settings.AimPart].Position)
            if vis then
                local mag = (Vector2.new(pos.X, pos.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude
                if mag < dist then dist = mag; target = p.Character[Settings.AimPart] end
            end
        end
    end
    return target
end

UserInputService.InputBegan:Connect(function(i, g)
    if not g and (i.KeyCode == Settings.AimbotKey or i.UserInputType == Settings.AimbotKey) then Settings.IsAiming = true end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.KeyCode == Settings.AimbotKey or i.UserInputType == Settings.AimbotKey then Settings.IsAiming = false end
end)

local OriginalLighting = {Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness, TimeOfDay = Lighting.TimeOfDay}
local wasFullbright, wasBlackSky = false, false

RunService.RenderStepped:Connect(function()
    local currentCam = workspace.CurrentCamera
    if not currentCam then return end

    if FOVCircle then
        FOVCircle.Position = Vector2.new(Mouse.X, Mouse.Y + 36) 
        FOVCircle.Radius = tonumber(Settings.FOVCircleSize) or 150
        FOVCircle.Visible = Settings.ShowFOVCircle and Settings.Aimbot
    end

    local char = LocalPlayer.Character
    if char and char:FindFirstChild("Humanoid") then
        local hum = char.Humanoid
        
        if tonumber(Settings.FOV) then currentCam.FieldOfView = tonumber(Settings.FOV) end
        
        if Settings.Spinbot and char:FindFirstChild("HumanoidRootPart") then char.HumanoidRootPart.CFrame *= CFrame.Angles(0, math.rad(60), 0) end
        if Settings.AutoHeal then hum.Health = hum.MaxHealth end
    end

    if Settings.TriggerBot then
        local target = Mouse.Target
        if target and target.Parent then
            local model = target.Parent:FindFirstChild("Humanoid") and target.Parent or target.Parent.Parent:FindFirstChild("Humanoid") and target.Parent.Parent
            if model and model:IsA("Model") then
                local player = Players:GetPlayerFromCharacter(model)
                if player and player ~= LocalPlayer then
                    if not (Settings.TeamCheck and player.Team == LocalPlayer.Team) then
                        pcall(function() mouse1click() end)
                    end
                end
            end
        end
    end

    if Settings.Fullbright then
        if not wasFullbright then wasFullbright = true end
        Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.Ambient = Color3.new(1,1,1)
    else
        if wasFullbright and not Settings.BlackSky then
            Lighting.Brightness = OriginalLighting.Brightness; Lighting.Ambient = OriginalLighting.Ambient; Lighting.TimeOfDay = OriginalLighting.TimeOfDay
            wasFullbright = false
        end
    end
    
    if Settings.NoShadows then Lighting.GlobalShadows = false end
    
    if Settings.BlackSky then
        if not wasBlackSky then wasBlackSky = true end
        Lighting.Ambient = Color3.new(0,0,0); Lighting.OutdoorAmbient = Color3.new(0,0,0); Lighting.TimeOfDay = "00:00:00"
    else
        if wasBlackSky and not Settings.Fullbright then
            Lighting.Ambient = OriginalLighting.Ambient; Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient; Lighting.TimeOfDay = OriginalLighting.TimeOfDay
            wasBlackSky = false
        end
    end
    
    if Settings.RemoveFog then Lighting.FogEnd = 100000; if Lighting:FindFirstChildOfClass("Atmosphere") then Lighting:FindFirstChildOfClass("Atmosphere").Density = 0 end end
    
    if Settings.RainbowUI then 
        MainStroke.Color = Color3.fromHSV(tick()%5/5, 0.8, 1); SideStroke.Color = Color3.fromHSV(tick()%5/5, 0.8, 1) 
    else
        MainStroke.Color = Color3.fromRGB(45, 45, 55); SideStroke.Color = Color3.fromRGB(40, 40, 50)
    end

    if Settings.Aimbot and Settings.IsAiming then
        local t = GetClosest()
        if t then 
            if Settings.TargetPrediction and t.Parent:FindFirstChild("HumanoidRootPart") then
                local velocity = t.Parent.HumanoidRootPart.Velocity
                currentCam.CFrame = CFrame.new(currentCam.CFrame.Position, t.Position + (velocity * 0.1))
            else
                currentCam.CFrame = CFrame.new(currentCam.CFrame.Position, t.Position) 
            end
        end
    end

    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local drawings = GetDrawings(p)
            
            if p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Head") and p.Character.Humanoid.Health > 0 then
                local root = p.Character.HumanoidRootPart
                local head = p.Character.Head
                
                if drawings and drawings.Tracer then
                    local pos, onScreen = currentCam:WorldToViewportPoint(root.Position)
                    local headPos, headOnScreen = currentCam:WorldToViewportPoint(head.Position)
                    
                    if not (Settings.TeamCheck and p.Team == LocalPlayer.Team) then
                        if Settings.Tracers and onScreen and pos.Z > 0 then
                            drawings.Tracer.From = Vector2.new(currentCam.ViewportSize.X / 2, currentCam.ViewportSize.Y)
                            drawings.Tracer.To = Vector2.new(pos.X, pos.Y)
                            drawings.Tracer.Color = Settings.ESPColor
                            drawings.Tracer.Visible = true
                        else
                            drawings.Tracer.Visible = false
                        end
                        
                        if Settings.ESPNames and headOnScreen and headPos.Z > 0 then
                            drawings.Name.Position = Vector2.new(headPos.X, headPos.Y - 25)
                            drawings.Name.Text = p.Name
                            drawings.Name.Color = Settings.ESPColor
                            drawings.Name.Visible = true
                        else
                            drawings.Name.Visible = false
                        end
                    else
                        drawings.Tracer.Visible = false; drawings.Name.Visible = false
                    end
                end
            else
                if drawings then drawings.Tracer.Visible = false; drawings.Name.Visible = false end
            end
        end
    end
end)

UserInputService.JumpRequest:Connect(function()
    if Settings.InfJump and LocalPlayer.Character then LocalPlayer.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

RunService.Stepped:Connect(function()
    if Settings.Noclip and LocalPlayer.Character then
        for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
            if v:IsA("BasePart") then v.CanCollide = false end
        end
    end
end)

-- Watermark Loop
local wm = Instance.new("TextLabel", SharkGui)
wm.Name = "Watermark"; wm.Size = UDim2.new(0,220,0,30); wm.Position = UDim2.new(0,15,0,15)
wm.BackgroundColor3 = Color3.fromRGB(15,15,18); wm.TextColor3 = Color3.new(0.9,0.9,0.9); 
wm.Font = Enum.Font.GothamMedium; wm.TextSize = 14; Instance.new("UICorner", wm).CornerRadius = UDim.new(0,8)
Instance.new("UIStroke", wm).Color = Color3.fromRGB(0, 150, 255)

local playerThumbnail = Instance.new("ImageLabel", wm)
playerThumbnail.Size = UDim2.new(0, 24, 0, 24); playerThumbnail.Position = UDim2.new(0, 3, 0, 3)
playerThumbnail.BackgroundTransparency = 1; Instance.new("UICorner", playerThumbnail).CornerRadius = UDim.new(1,0)
pcall(function() playerThumbnail.Image = Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48) end)

task.spawn(function()
    while task.wait(0.5) do
        wm.Visible = Settings.Watermark
        wm.Text = string.format("       SHARK | %s | %d FPS", LocalPlayer.Name, 1/RunService.RenderStepped:Wait())
    end
end)

-- Anti-AFK
if getconnections then
    for _, connection in pairs(getconnections(LocalPlayer.Idled)) do
        if Settings.AntiAFK then connection:Disable() end
    end
end
