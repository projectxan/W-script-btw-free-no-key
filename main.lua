-- LocalScript: Anti-Cheat Friendly Float-Move Set TP Panel + Speed Changer (Local Only)
-- Place in: StarterPlayer > StarterPlayerScripts

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("SetTP_LocalGui")
if existing then
	existing:Destroy()
end

-- Movement tuning (adjustable live in GUI)
local moveSpeed = 45 -- studs/sec while moving to TP
local MIN_SPEED = 10
local MAX_SPEED = 200
local SPEED_STEP = 15
local FLOAT_HEIGHT = 3.5 -- studs lifted above ground/target during float
local ARRIVAL_DISTANCE = 3.0

local savedPos = nil
local isMoving = false
local floatEnabled = true
local moveConnection = nil
local floatAttachment = nil
local floatAlignPos = nil
local floatAlignOri = nil

local statusLabel -- forward declared for stopMoving

local function getCharacterParts()
	local char = player.Character or player.CharacterAdded:Wait()
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, humanoid
end

local function clearFloatConstraints()
	if floatAlignPos then floatAlignPos:Destroy() floatAlignPos = nil end
	if floatAlignOri then floatAlignOri:Destroy() floatAlignOri = nil end
	if floatAttachment then floatAttachment:Destroy() floatAttachment = nil end
end

local function stopMoving(statusText, color)
	isMoving = false
	if moveConnection then
		moveConnection:Disconnect()
		moveConnection = nil
	end
	clearFloatConstraints()

	local _, _, humanoid = getCharacterParts()
	if humanoid then
		humanoid.PlatformStand = false
	end

	if statusText and statusLabel then
		statusLabel.Text = statusText
		statusLabel.TextColor3 = color or Color3.fromRGB(165, 178, 210)
	end
end

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SetTP_LocalGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Main Panel (Compact Dark Mode)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 178, 0, 216)
mainFrame.Position = UDim2.new(0.05, 0, 0.35, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
mainFrame.BackgroundTransparency = 0.08
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local mainStroke = Instance.new("UIStroke", mainFrame)
mainStroke.Color = Color3.fromRGB(55, 115, 255)
mainStroke.Thickness = 1.2
mainStroke.Transparency = 0.35

-- Header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 28)
header.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
header.BorderSizePixel = 0
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local headerFix = Instance.new("Frame")
headerFix.Size = UDim2.new(1, 0, 0, 10)
headerFix.Position = UDim2.new(0, 0, 1, -10)
headerFix.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
headerFix.BorderSizePixel = 0
headerFix.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -54, 1, 0)
title.Position = UDim2.new(0, 10, 0, 0)
title.BackgroundTransparency = 1
title.Text = "SET TP FLOAT"
title.TextColor3 = Color3.fromRGB(240, 244, 255)
title.TextSize = 11
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.new(0, 22, 0, 20)
hideBtn.Position = UDim2.new(1, -48, 0.5, -10)
hideBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 74)
hideBtn.Text = "-"
hideBtn.TextColor3 = Color3.fromRGB(235, 240, 255)
hideBtn.TextSize = 14
hideBtn.Font = Enum.Font.GothamBold
hideBtn.BorderSizePixel = 0
hideBtn.Parent = header
Instance.new("UICorner", hideBtn).CornerRadius = UDim.new(0, 6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 22, 0, 20)
closeBtn.Position = UDim2.new(1, -24, 0.5, -10)
closeBtn.BackgroundColor3 = Color3.fromRGB(190, 42, 60)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 11
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 0
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 16)
statusLabel.Position = UDim2.new(0, 8, 0, 32)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "No TP saved"
statusLabel.TextColor3 = Color3.fromRGB(165, 178, 210)
statusLabel.TextSize = 10
statusLabel.Font = Enum.Font.Gotham
statusLabel.Parent = mainFrame

local function makeButton(text, yOffset, bgColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -16, 0, 26)
	btn.Position = UDim2.new(0, 8, 0, yOffset)
	btn.BackgroundColor3 = bgColor
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 11
	btn.Font = Enum.Font.GothamBold
	btn.BorderSizePixel = 0
	btn.Parent = mainFrame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	return btn
end

local setTpBtn = makeButton("SET TP", 50, Color3.fromRGB(38, 108, 245))
local moveTpBtn = makeButton("MOVE TO TP", 80, Color3.fromRGB(34, 155, 96))
local floatToggleBtn = makeButton("FLOAT: ON", 110, Color3.fromRGB(70, 90, 155))

-- Speed Changer Row: [-] [SPD: 45] [+]
local speedRow = Instance.new("Frame")
speedRow.Size = UDim2.new(1, -16, 0, 26)
speedRow.Position = UDim2.new(0, 8, 0, 140)
speedRow.BackgroundTransparency = 1
speedRow.Parent = mainFrame

local speedDownBtn = Instance.new("TextButton")
speedDownBtn.Size = UDim2.new(0, 32, 1, 0)
speedDownBtn.Position = UDim2.new(0, 0, 0, 0)
speedDownBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 74)
speedDownBtn.Text = "-"
speedDownBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
speedDownBtn.TextSize = 14
speedDownBtn.Font = Enum.Font.GothamBold
speedDownBtn.BorderSizePixel = 0
speedDownBtn.Parent = speedRow
Instance.new("UICorner", speedDownBtn).CornerRadius = UDim.new(0, 7)

local speedBox = Instance.new("TextBox")
speedBox.Size = UDim2.new(1, -72, 1, 0)
speedBox.Position = UDim2.new(0, 36, 0, 0)
speedBox.BackgroundColor3 = Color3.fromRGB(26, 31, 46)
speedBox.Text = tostring(moveSpeed)
speedBox.PlaceholderText = "SPD"
speedBox.ClearTextOnFocus = false
speedBox.TextColor3 = Color3.fromRGB(130, 210, 255)
speedBox.TextSize = 11
speedBox.Font = Enum.Font.GothamBold
speedBox.BorderSizePixel = 0
speedBox.Parent = speedRow
Instance.new("UICorner", speedBox).CornerRadius = UDim.new(0, 7)

local speedUpBtn = Instance.new("TextButton")
speedUpBtn.Size = UDim2.new(0, 32, 1, 0)
speedUpBtn.Position = UDim2.new(1, -32, 0, 0)
speedUpBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 74)
speedUpBtn.Text = "+"
speedUpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
speedUpBtn.TextSize = 14
speedUpBtn.Font = Enum.Font.GothamBold
speedUpBtn.BorderSizePixel = 0
speedUpBtn.Parent = speedRow
Instance.new("UICorner", speedUpBtn).CornerRadius = UDim.new(0, 7)

local removeTpBtn = makeButton("REMOVE TP", 174, Color3.fromRGB(175, 48, 62))

-- Floating Show Pill
local showPill = Instance.new("TextButton")
showPill.Size = UDim2.new(0, 78, 0, 28)
showPill.Position = mainFrame.Position
showPill.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
showPill.Text = "SET TP"
showPill.TextColor3 = Color3.fromRGB(240, 244, 255)
showPill.TextSize = 11
showPill.Font = Enum.Font.GothamBold
showPill.BorderSizePixel = 0
showPill.Visible = false
showPill.Active = true
showPill.Parent = screenGui
Instance.new("UICorner", showPill).CornerRadius = UDim.new(1, 0)
local pillStroke = Instance.new("UIStroke", showPill)
pillStroke.Color = Color3.fromRGB(55, 115, 255)
pillStroke.Thickness = 1.2

-- Drag support (Touch + Mouse)
local function makeDraggable(handle, target)
	local dragging, dragStart, startPos = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

makeDraggable(header, mainFrame)
makeDraggable(showPill, showPill)

local function setSpeed(newSpeed)
	newSpeed = math.clamp(math.floor(newSpeed + 0.5), MIN_SPEED, MAX_SPEED)
	moveSpeed = newSpeed
	speedBox.Text = tostring(moveSpeed)
end

speedDownBtn.MouseButton1Click:Connect(function()
	setSpeed(moveSpeed - SPEED_STEP)
end)

speedUpBtn.MouseButton1Click:Connect(function()
	setSpeed(moveSpeed + SPEED_STEP)
end)

speedBox.FocusLost:Connect(function()
	local parsed = tonumber(speedBox.Text)
	if parsed then
		setSpeed(parsed)
	else
		speedBox.Text = tostring(moveSpeed)
	end
end)

local function startFloatMove()
	if not savedPos then
		statusLabel.Text = "Set a TP first"
		statusLabel.TextColor3 = Color3.fromRGB(255, 195, 85)
		return
	end

	local _, hrp, humanoid = getCharacterParts()
	if not hrp or not humanoid then return end

	if isMoving then
		stopMoving("Cancelled", Color3.fromRGB(255, 195, 85))
		moveTpBtn.Text = "MOVE TO TP"
		return
	end

	isMoving = true
	moveTpBtn.Text = "STOP"

	clearFloatConstraints()

	if floatEnabled then
		floatAttachment = Instance.new("Attachment")
		floatAttachment.Parent = hrp

		floatAlignPos = Instance.new("AlignPosition")
		floatAlignPos.Mode = Enum.PositionAlignmentMode.OneAttachment
		floatAlignPos.Attachment0 = floatAttachment
		floatAlignPos.Position = hrp.Position + Vector3.new(0, FLOAT_HEIGHT, 0)
		floatAlignPos.MaxForce = 25000
		floatAlignPos.Responsiveness = 18
		floatAlignPos.Parent = hrp

		floatAlignOri = Instance.new("AlignOrientation")
		floatAlignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
		floatAlignOri.Attachment0 = floatAttachment
		floatAlignOri.MaxTorque = 15000
		floatAlignOri.Responsiveness = 12
		floatAlignOri.Parent = hrp
	end

	moveConnection = RunService.Heartbeat:Connect(function(dt)
		if not isMoving or not hrp.Parent then
			stopMoving()
			return
		end

		local targetPos = savedPos + Vector3.new(0, floatEnabled and FLOAT_HEIGHT or 0, 0)
		local toTarget = targetPos - hrp.Position
		local dist = toTarget.Magnitude

		if dist <= ARRIVAL_DISTANCE then
			moveTpBtn.Text = "MOVE TO TP"
			stopMoving("Arrived!", Color3.fromRGB(95, 225, 145))
			return
		end

		local step = math.min(dist, moveSpeed * dt)
		local nextPos = hrp.Position + toTarget.Unit * step

		-- Match requested speed directly so anti-cheat speed checks see real velocity
		local desiredVel = toTarget.Unit * moveSpeed
		hrp.AssemblyLinearVelocity = desiredVel

		if floatEnabled and floatAlignPos then
			floatAlignPos.Position = nextPos
		else
			humanoid:MoveTo(savedPos)
		end

		local actualSpeed = hrp.AssemblyLinearVelocity.Magnitude
		statusLabel.Text = string.format("%.0f/%.0f s/s | %.0f", actualSpeed, moveSpeed, dist)
		statusLabel.TextColor3 = Color3.fromRGB(115, 185, 255)
	end)
end

setTpBtn.MouseButton1Click:Connect(function()
	local _, hrp = getCharacterParts()
	if hrp then
		savedPos = hrp.Position
		statusLabel.Text = "TP saved!"
		statusLabel.TextColor3 = Color3.fromRGB(95, 225, 145)
	end
end)

moveTpBtn.MouseButton1Click:Connect(startFloatMove)

floatToggleBtn.MouseButton1Click:Connect(function()
	floatEnabled = not floatEnabled
	floatToggleBtn.Text = floatEnabled and "FLOAT: ON" or "FLOAT: OFF"
	floatToggleBtn.BackgroundColor3 = floatEnabled and Color3.fromRGB(70, 90, 155) or Color3.fromRGB(65, 68, 78)
	if not floatEnabled then
		clearFloatConstraints()
	end
end)

removeTpBtn.MouseButton1Click:Connect(function()
	savedPos = nil
	moveTpBtn.Text = "MOVE TO TP"
	stopMoving("TP removed", Color3.fromRGB(255, 110, 120))
end)

hideBtn.MouseButton1Click:Connect(function()
	showPill.Position = mainFrame.Position
	mainFrame.Visible = false
	showPill.Visible = true
end)

showPill.MouseButton1Click:Connect(function()
	mainFrame.Position = showPill.Position
	showPill.Visible = false
	mainFrame.Visible = true
end)

closeBtn.MouseButton1Click:Connect(function()
	moveTpBtn.Text = "MOVE TO TP"
	stopMoving()
	screenGui:Destroy()
end)
