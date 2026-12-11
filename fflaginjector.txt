-- fflag Injector [Beta] by @realz29001
-- Compatible with Delta, supports .json input, M4SA Quality, FPS/Ping Counter (Venyx style)

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local TweenService = game:GetService("TweenService")

-- UI Library Setup
local library = {
    Color = Color3.fromRGB(30, 30, 35),
    Accent = Color3.fromRGB(80, 100, 255),
    TextColor = Color3.fromRGB(240, 240, 240),
    Font = Enum.Font.GothamBold
}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "fflag Injector [Beta]"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 320, 0, 450)
MainFrame.Position = UDim2.new(0.5, -160, 0.5, -225)
MainFrame.BackgroundColor3 = library.Color
MainFrame.BorderSizePixel = 0
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui

-- Rounded Corners (Simulated via ImageLabel or Clip)
local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = MainFrame

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 50)
Header.BackgroundColor3 = library.Accent
Header.BorderSizePixel = 0
Header.Name = "Header"
Header.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -20, 1, -20)
Title.Position = UDim2.new(0, 10, 0, 10)
Title.Font = library.Font
Title.TextColor3 = library.TextColor
Title.TextSize = 14
Title.Text = "fflag Injector [Beta]"
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

-- Beta Badge (Rounded Rect)
local BetaBadge = Instance.new("Frame")
BetaBadge.Size = UDim2.new(0, 40, 0, 16)
BetaBadge.Position = UDim2.new(1, -50, 0, 17)
BetaBadge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
BetaBadge.BorderSizePixel = 0
BetaBadge.Name = "BetaBadge"
BetaBadge.Parent = Header

local BetaCorner = Instance.new("UICorner")
BetaCorner.CornerRadius = UDim.new(0, 8)
BetaCorner.Parent = BetaBadge

local BetaText = Instance.new("TextLabel")
BetaText.Size = UDim2.new(1, 0, 1, 0)
BetaText.Font = library.Font
BetaText.TextColor3 = library.Accent
BetaText.TextSize = 10
BetaText.Text = "BETA"
BetaText.TextXAlignment = Enum.TextXAlignment.Center
BetaText.TextYAlignment = Enum.TextYAlignment.Center
BetaText.Parent = BetaBadge

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(0, 100, 0, 20)
SubTitle.Position = UDim2.new(0, 10, 0, 35)
SubTitle.Font = library.Font
SubTitle.TextColor3 = Color3.fromRGB(180, 180, 180)
SubTitle.TextSize = 10
SubTitle.Text = "by @realz29001"
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.Parent = Header

-- Control Buttons (Minimize, Close)
local function createControlButton(xPos, icon, action)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 20, 0, 20)
    btn.Position = UDim2.new(1, -xPos, 0, 15)
    btn.BackgroundColor3 = library.Color
    btn.BorderSizePixel = 0
    btn.Text = icon
    btn.TextColor3 = library.TextColor
    btn.TextSize = 12
    btn.Font = library.Font
    btn.Parent = Header
    btn.MouseButton1Click:Connect(action)
    return btn
end

createControlButton(40, "−", function()
    -- Minimize logic: hide body, show header only
    MainFrame.Size = UDim2.new(0, 320, 0, 50)
    TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, 320, 0, 50)}):Play()
    -- Toggle state handled by clicking header again
end)

createControlButton(20, "×", function()
    ScreenGui:Destroy()
end)

-- Tabs System
local TabContainer = Instance.new("ScrollingFrame")
TabContainer.Size = UDim2.new(1, 0, 1, -50)
TabContainer.Position = UDim2.new(0, 0, 0, 50)
TabContainer.BackgroundTransparency = 1
TabContainer.ScrollBarThickness = 0
TabContainer.Name = "TabContainer"
TabContainer.Parent = MainFrame

local function createTab(name)
    local tab = Instance.new("Frame")
    tab.Size = UDim2.new(1, -20, 1, -20)
    tab.Position = UDim2.new(0, 10, 0, 10)
    tab.BackgroundTransparency = 1
    tab.Visible = false
    tab.Name = name
    tab.Parent = TabContainer
    return tab
end

local FFlagTab = createTab("FFlag")
local SettingsTab = createTab("Settings")

-- Tab Switcher Logic
local activeTab = "FFlag"
local tabButtons = {}

local function switchTab(tabName)
    activeTab = tabName
    for _, tab in pairs(TabContainer:GetChildren()) do
        if tab:IsA("Frame") then
            tab.Visible = (tab.Name == tabName)
        end
    end
    for _, btn in pairs(tabButtons) do
        if btn.Name == tabName then
            btn.BackgroundColor3 = library.Accent
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
            btn.TextColor3 = library.TextColor
        end
    end
end

-- Create Tab Buttons
for i, tabName in ipairs({"FFlag", "Settings"}) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.5, 0, 0, 30)
    btn.Position = UDim2.new((i-1)*0.5, 0, 0, 52)
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
    btn.BorderSizePixel = 0
    btn.Text = tabName
    btn.TextColor3 = library.TextColor
    btn.TextSize = 12
    btn.Font = library.Font
    btn.Name = tabName
    btn.Parent = MainFrame
    btn.MouseButton1Click:Connect(function() switchTab(tabName) end)
    table.insert(tabButtons, btn)
end
switchTab("FFlag")

-- Dragging Logic
local dragging, dragInput, dragStart, startPos = false
MainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragStart = input.Position
        startPos = MainFrame.Position
        MainFrame.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement then
                dragInput = input
            end
        end)
    end
end)
MainFrame.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
        if dragInput then
            dragInput = nil
        end
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- Content: FFlag Tab
local TextLabelInput = Instance.new("TextLabel")
TextLabelInput.Size = UDim2.new(1, -20, 0, 40)
TextLabelInput.Position = UDim2.new(0, 10, 0, 10)
TextLabelInput.Text = "Paste FFlags here (One per line or .json format):"
TextLabelInput.TextColor3 = library.TextColor
TextLabelInput.TextSize = 12
TextLabelInput.Font = library.Font
TextLabelInput.Parent = FFlagTab

local TextBoxInput = Instance.new("TextBox")
TextBoxInput.Size = UDim2.new(1, -20, 200, 0)
TextBoxInput.Position = UDim2.new(0, 10, 0, 50)
TextBoxInput.PlaceholderText = "Example:\nFFlag.ForceSmoothCameraSpeed true\nor\n{\"FFlag.ForceSmoothCameraSpeed\": true}"
TextBoxInput.TextColor3 = library.TextColor
TextBoxInput.TextSize = 12
TextBoxInput.Font = library.Font
TextBoxInput.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
TextBoxInput.BorderSizePixel = 0
TextBoxInput.Parent = FFlagTab

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.new(0.4, 0, 0, 30)
ClearBtn.Position = UDim2.new(0, 10, 0, 260)
ClearBtn.Text = "Clear"
ClearBtn.TextColor3 = library.TextColor
ClearBtn.TextSize = 12
ClearBtn.Font = library.Font
ClearBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 65)
ClearBtn.MouseButton1Click:Connect(function() TextBoxInput.Text = "" end)
ClearBtn.Parent = FFlagTab

local ApplyBtn = Instance.new("TextButton")
ApplyBtn.Size = UDim2.new(0.4, 0, 0, 30)
ApplyBtn.Position = UDim2.new(0.6, 0, 0, 260)