repeat
    task.wait()
until game:IsLoaded()

local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local chr = LP.Character or LP.CharacterAdded:Wait()
local hum = chr:WaitForChild("Humanoid")
local hrp = chr:WaitForChild("HumanoidRootPart")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

LP.CharacterAdded:Connect(function(char)
    chr = char
    hum = chr:WaitForChild("Humanoid")
    hrp = chr:WaitForChild("HumanoidRootPart")
end)

local TweenService = game:GetService("TweenService")
local Time = workspace:WaitForChild("RoundTimerPart", 15)
local bag
getgenv().auto = false
getgenv().reset = false
local map
local speed = 20
local tween = nil
local bagCount = 0
local bagCapacity = 50
local bagFull = false
local resetRequested = false
local GC = getconnections or get_signal_cons
local StarterGui = game:GetService("StarterGui")
local farmtext
local speedtext
local resettext
local antiflingtext
local bagtext
local antiafktext

getgenv().AntiFling = false
local flingPartsMemory = {}
local safeFrameMemory = nil
local currentHeartbeatConnection = nil

local function RestorePlayersCollision()
    for part, originalValue in pairs(flingPartsMemory) do
        if part and part.Parent then
            pcall(function() part.CanCollide = originalValue end)
        end
    end
    table.clear(flingPartsMemory)
    safeFrameMemory = nil
end

local function ProcessAntiFling()
    if not getgenv().AntiFling then return end
    local currentChr = LP.Character
    local currentHum = currentChr and currentChr:FindFirstChildOfClass("Humanoid")
    local currentHrp = currentChr and currentChr:FindFirstChild("HumanoidRootPart")
    
    local seenParts = {}
    for _, otherPlayer in ipairs(Players:GetPlayers()) do
        if otherPlayer ~= LP and otherPlayer.Character then
            for _, part in ipairs(otherPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    seenParts[part] = true
                    if flingPartsMemory[part] == nil then 
                        flingPartsMemory[part] = part.CanCollide
                    end
                    if part.CanCollide then 
                        part.CanCollide = false 
                    end
                end
            end
        end
    end
    
    for part, originalValue in pairs(flingPartsMemory) do
        if not seenParts[part] then
            if part and part.Parent then
                pcall(function() part.CanCollide = originalValue end)
            end
            flingPartsMemory[part] = nil
        end
    end
    
    if not currentHrp or not currentHum or currentHum.Health <= 0 or currentHrp.Anchored then 
        safeFrameMemory = nil 
        return 
    end
    
    local velocity = currentHrp.AssemblyLinearVelocity or Vector3.zero
    local spin = (currentHrp.AssemblyAngularVelocity or Vector3.zero).Magnitude
    local speedMagnitude = velocity.Magnitude
    local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
    
    if speedMagnitude ~= speedMagnitude or spin ~= spin or speedMagnitude == math.huge or spin == math.huge
        or horizontalSpeed > 180 or velocity.Y > 180 or spin > 100 then
        
        for _, part in ipairs(currentChr:GetDescendants()) do
            if part:IsA("BasePart") then
                part.AssemblyLinearVelocity = Vector3.zero
                part.AssemblyAngularVelocity = Vector3.zero
            end
        end
        if safeFrameMemory and safeFrameMemory.Character == currentChr then 
            currentHrp.CFrame = safeFrameMemory.Frame 
        end
    elseif speedMagnitude <= 80 and spin <= 50 then
        safeFrameMemory = {
            Character = currentChr, 
            Frame = currentHrp.CFrame
        }
    end
end

-- workspace.MilBase.CoinContainer:GetChildren()[2]

workspace.DescendantAdded:Connect(function(m)
    if m:IsA("Model") and m.Name == "CoinContainer" then
        map = m
        bag = LP:WaitForChild("PlayerGui"):WaitForChild("MainGUI"):WaitForChild("Game"):WaitForChild("CoinBags"):WaitForChild("Container"):WaitForChild("SnowToken"):WaitForChild("CurrencyFrame"):WaitForChild("Icon"):WaitForChild("Coins")
    end
end)


local function GetMap()
    for _, coinmap in pairs(workspace:GetDescendants()) do
        if coinmap:IsA("Model") and coinmap.Name == "CoinContainer" then
            bag = LP:WaitForChild("PlayerGui"):WaitForChild("MainGUI"):WaitForChild("Game"):WaitForChild("CoinBags"):WaitForChild("Container"):WaitForChild("SnowToken"):WaitForChild("CurrencyFrame"):WaitForChild("Icon"):WaitForChild("Coins")
            return coinmap
        end
    end
end

LP:WaitForChild("PlayerGui").ChildAdded:Connect(function(gui)
    if gui:IsA("Frame") and gui.Name == "MainGui" then
        bag = gui:WaitForChild("Game"):WaitForChild("CoinBags"):WaitForChild("Container"):WaitForChild("SnowToken"):WaitForChild("CurrencyFrame"):WaitForChild("Icon"):WaitForChild("Coins")
    end
end)

task.spawn(function()
    while task.wait(1) do
        if not map then
            map = GetMap()
        end
    end
end)
local tween = nil
local gameplay = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Gameplay")
local coinCollectedRemote = gameplay:FindFirstChild("CoinCollected")

if coinCollectedRemote and coinCollectedRemote:IsA("RemoteEvent") then
    coinCollectedRemote.OnClientEvent:Connect(function(id, count, capacity)
        if id ~= "SnowToken" then return end
        bagCount = count
        if typeof(capacity) == "number" and capacity > 0 then 
            bagCapacity = capacity 
        end
        bagFull = bagCount >= bagCapacity
    end)
end

local coinsStartedRemote = gameplay:FindFirstChild("CoinsStarted")
if coinsStartedRemote and coinsStartedRemote:IsA("RemoteEvent") then
    coinsStartedRemote.OnClientEvent:Connect(function()
        bagCount = 0
        bagFull = false
        resetRequested = false
    end)
end

local selectedLanguage = nil

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LanguageSelectionGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = CoreGui

local window = Instance.new("Frame")
window.Name = "Window"
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.Size = UDim2.fromScale(0.45, 0.35)
window.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
window.BorderSizePixel = 0
window.Active = true
window.Parent = screenGui

local dragging = false
local dragInput
local dragStart
local startPos

local function updateDrag(input)
	local delta = input.Position - dragStart
	window.Position = UDim2.new(
		startPos.X.Scale,
		startPos.X.Offset + delta.X,
		startPos.Y.Scale,
		startPos.Y.Offset + delta.Y
	)
end

window.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = window.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

window.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)

local dragConnection
dragConnection = UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		updateDrag(input)
	end
end)


local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(400, 240)
sizeConstraint.MinSize = Vector2.new(260, 170)
sizeConstraint.Parent = window

-- Скругление углов окна
local windowCorner = Instance.new("UICorner")
windowCorner.CornerRadius = UDim.new(0.08, 0)
windowCorner.Parent = window


local windowStroke = Instance.new("UIStroke")
windowStroke.Color = Color3.fromRGB(60, 60, 60)
windowStroke.Thickness = 1.5
windowStroke.Parent = window


local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0.08, 0)
padding.PaddingBottom = UDim.new(0.08, 0)
padding.PaddingLeft = UDim.new(0.08, 0)
padding.PaddingRight = UDim.new(0.08, 0)
padding.Parent = window


local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Vertical
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
listLayout.Padding = UDim.new(0.08, 0)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = window


local title = Instance.new("TextLabel")
title.Name = "Title"
title.LayoutOrder = 1
title.Size = UDim2.new(1, 0, 0.3, 0)
title.BackgroundTransparency = 1
title.Text = "Choose your language / Выбери свой язык"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextScaled = true
title.Parent = window

local titleTextConstraint = Instance.new("UITextSizeConstraint")
titleTextConstraint.MaxTextSize = 20
titleTextConstraint.MinTextSize = 12
titleTextConstraint.Parent = title


local function createLanguageButton(name, text, layoutOrder)
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = layoutOrder
	button.Size = UDim2.new(0.9, 0, 0.25, 0)
	button.BackgroundColor3 = Color3.fromRGB(65, 65, 65)
	button.Text = text
	button.TextColor3 = Color3.fromRGB(240, 240, 240)
	button.Font = Enum.Font.GothamMedium
	button.TextScaled = true
	button.AutoButtonColor = false
	button.Parent = window

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(100, 100, 100)
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local textConstraint = Instance.new("UITextSizeConstraint")
	textConstraint.MaxTextSize = 18
	textConstraint.MinTextSize = 12
	textConstraint.Parent = button

	local hoverTween = TweenService:Create(button, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(90, 90, 90)})
	local normalTween = TweenService:Create(button, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(65, 65, 65)})

	button.MouseEnter:Connect(function()
		hoverTween:Play()
	end)

	button.MouseLeave:Connect(function()
		normalTween:Play()
	end)

	return button
end

local englishButton = createLanguageButton("EnglishButton", "English", 2)
local russianButton = createLanguageButton("RussianButton", "Русский", 3)

local function selectLanguage(lang)
	selectedLanguage = lang
	if dragConnection then
		dragConnection:Disconnect()
	end
	screenGui:Destroy()
end

englishButton.MouseButton1Click:Connect(function()
	selectLanguage("English")
end)

russianButton.MouseButton1Click:Connect(function()
	selectLanguage("Russian")
end)


repeat
	task.wait(0.1)
until selectedLanguage ~= nil

if selectedLanguage == "English" then
    farmtext = "Auto Farm"
    speedtext = "Speed of farm"
    resettext = "If bag full reset"
    antiflingtext = "Anti Fling"
    bagtext = "Bag"
    antiafktext = "Anti AFK"
elseif selectedLanguage == "Russian" then
    farmtext = "Авто Фарм"
    speedtext = "Скорость фарма"
    resettext = "Ресет при фул мешке"
    antiflingtext = "Анти Флинг"
    bagtext = "Мешок"
    antiafktext = "Анти АФК"
end
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/FunnyBefange/Library/refs/heads/main/library.lua", true))()

local Window = Library:CreateWindow("Murder Mystery 2")

Window:AddToggle({
text = farmtext,
flag = "toggle",
callback = function(state)
getgenv().auto = state
if not state then
    local bv = hrp:FindFirstChild("FarmVelocity")
    local bg = hrp:FindFirstChild("FarmGyro")
    if bv then bv:Destroy() end
    if bg then bg:Destroy() end
    if tween then
        tween:Cancel()
    end
    return
end

task.spawn(function()
if LP:GetAttribute("Alive") == true then
local bv = hrp:FindFirstChild("FarmVelocity") or Instance.new("BodyVelocity")
bv.Name = "FarmVelocity"
bv.Velocity = Vector3.new(0, 0, 0)
bv.MaxForce = Vector3.new(0, math.huge, 0)
bv.Parent = hrp
end

while getgenv().auto do
    if not map then
        task.wait(1)
        continue
    end
    if LP:GetAttribute("Alive") == true and Time and Time:GetAttribute("Time") > 0 then
    for _, coin in pairs(map:GetChildren()) do
        if not state then break end
        if coin:IsA("Part") and coin.Name == "Coin_Server" and coin:FindFirstChild("TouchInterest") and coin:FindFirstChild("CoinVisual") then
            local rass = (hrp.Position - coin.Position).Magnitude
            if rass <= 100 then
            local distance = (hrp.Position - coin.Position).Magnitude / speed
            tween = TweenService:Create(hrp, TweenInfo.new(distance, Enum.EasingStyle.Linear), {CFrame = coin.CFrame} )
            tween:Play()
            tween.Completed:Wait()
            task.wait(0.1)
            if not getgenv().auto then return end
            end
        end
        end
    end
task.wait(0.1)
end
end)
end
})

Window:AddSlider({
text = speedtext,
min = 1,
max = 25,
value = 20,
dual = true,
callback = function(SPEED)
speed = tonumber(SPEED)
end
})

Window:AddToggle({
text = resettext,
flag = "toggle",
callback = function(v)
getgenv().reset = v
if not v then 
    resetRequested = false
    return 
end
task.spawn(function()
    while getgenv().reset do
        if bagFull and LP:GetAttribute("Alive") == true then
            local currentHum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if currentHum and currentHum.Health > 0 and not resetRequested then
                resetRequested = true
                if tween then tween:Cancel() end
                local hrp = LP.Character:FindFirstChild("HumanoidRootPart")
                local bv = hrp and hrp:FindFirstChild("FarmVelocity")
                if bv then bv:Destroy() end
                
                currentHum.Health = 0
                currentHum:ChangeState(Enum.HumanoidStateType.Dead)
            end
        end
        task.wait(0.5)
    end
end)
end
})


Window:AddToggle({
text = antiflingtext,
flag = "toggle",
callback = function(state)
    getgenv().AntiFling = state
    if not state then
        if currentHeartbeatConnection then
            currentHeartbeatConnection:Disconnect()
            currentHeartbeatConnection = nil
        end
        RestorePlayersCollision()
        return
    end
    if not currentHeartbeatConnection then
        currentHeartbeatConnection = game:GetService("RunService").PreSimulation:Connect(function()
            pcall(ProcessAntiFling)
        end)
    end
end
})


local idk = Window:AddLabel({
text = bagtext .. ": 0/50"
})

task.spawn(function()
while task.wait(0.3) do
    if LP:GetAttribute("Alive") == true and Time:GetAttribute("Time") > 0 then
        idk.Text = bagtext .. ": " .. tostring(bagCount) .. "/" .. tostring(bagCapacity) .. (bagFull and " FULL" or "")
    else
        idk.Text = bagtext .. ": 0/50"
    end
end
end)


Window:AddButton({
text = antiafktext,
flag = "button",
callback = function()
if GC then
for _,v in pairs(GC(LP.Idled)) do
if v.Disable then v:Disable() elseif v.Disconnect then v:Disconnect() end
end
else
local VirtualUser = cloneref(game:GetService("VirtualUser"))
LP.Idled:Connect(function()
VirtualUser:CaptureController()
VirtualUser:ClickButton2(Vector2.new())
end)
end
if antiafktext == "Anti AFK" then
StarterGui:SetCore("SendNotification", {
         Title = "Anti AFK Enabled!",
         Text = "",
         Duration = 5,
      })
elseif antiafktext == "Анти АФК" then
    StarterGui:SetCore("SendNotification", {
         Title = "Анти Афк включен!",
         Text = "",
         Duration = 5,
      })
end
end
})


Window:AddLabel({ text = "YT: FunnyBefange" })

Library:Init()
