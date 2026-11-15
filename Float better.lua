local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

-- Core Settings
local SelectedPlayer = nil
local IsEnabled = false
local PredictionAmount = 0.165
local GroundDepth = -2.45
local FloatUpHeight = 3.5
local NearRadius = 6

local Connection = nil
local BodyPosition = nil
local BodyGyro = nil

-- Guaranteed Visible PlayerGui
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
if PlayerGui:FindFirstChild("R6CleanTP_UI") then
	PlayerGui:FindFirstChild("R6CleanTP_UI"):Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "R6CleanTP_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

-- Compact Draggable Window
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 240, 0, 265)
MainFrame.Position = UDim2.new(0.5, -120, 0.5, -132)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 8)
MainCorner.Parent = MainFrame

-- Title Bar
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 34)
Title.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
Title.Text = "  R6 Flat Float TP"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MainFrame

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 8)
TitleCorner.Parent = Title

-- Target Label
local TargetLabel = Instance.new("TextLabel")
TargetLabel.Size = UDim2.new(1, -20, 0, 22)
TargetLabel.Position = UDim2.new(0, 10, 0, 40)
TargetLabel.BackgroundTransparency = 1
TargetLabel.Text = "Target: None"
TargetLabel.TextColor3 = Color3.fromRGB(180, 220, 255)
TargetLabel.Font = Enum.Font.GothamSemibold
TargetLabel.TextSize = 12
TargetLabel.TextXAlignment = Enum.TextXAlignment.Left
TargetLabel.Parent = MainFrame

-- Player Selection List
local PlayerList = Instance.new("ScrollingFrame")
PlayerList.Size = UDim2.new(1, -20, 0, 115)
PlayerList.Position = UDim2.new(0, 10, 0, 64)
PlayerList.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
PlayerList.BorderSizePixel = 0
PlayerList.ScrollBarThickness = 4
PlayerList.Parent = MainFrame

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 4)
ListLayout.Parent = PlayerList

-- Refresh Button
local RefreshBtn = Instance.new("TextButton")
RefreshBtn.Size = UDim2.new(1, -20, 0, 28)
RefreshBtn.Position = UDim2.new(0, 10, 0, 186)
RefreshBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
RefreshBtn.Text = "Refresh List"
RefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RefreshBtn.Font = Enum.Font.GothamSemibold
RefreshBtn.TextSize = 12
RefreshBtn.Parent = MainFrame

local RefreshCorner = Instance.new("UICorner")
RefreshCorner.CornerRadius = UDim.new(0, 6)
RefreshCorner.Parent = RefreshBtn

-- On/Off Toggle Button
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -20, 0, 34)
ToggleBtn.Position = UDim2.new(0, 10, 0, 220)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
ToggleBtn.Text = "OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.Parent = MainFrame

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius = UDim.new(0, 6)
ToggleCorner.Parent = ToggleBtn

-- Populate & Refresh Player List
local function PopulatePlayers()
	for _, child in ipairs(PlayerList:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local count = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			count = count + 1
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -6, 0, 24)
			btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
			btn.Text = "  " .. plr.Name
			btn.TextColor3 = Color3.fromRGB(240, 240, 240)
			btn.Font = Enum.Font.Gotham
			btn.TextSize = 12
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.Parent = PlayerList

			btn.MouseButton1Click:Connect(function()
				SelectedPlayer = plr
				TargetLabel.Text = "Target: " .. plr.Name
			end)
		end
	end
	PlayerList.CanvasSize = UDim2.new(0, 0, 0, count * 28)
end

RefreshBtn.MouseButton1Click:Connect(PopulatePlayers)
PopulatePlayers()

-- Cleanup Physics & Restore Character
local function CleanUp()
	if Connection then
		Connection:Disconnect()
		Connection = nil
	end
	if BodyPosition then
		BodyPosition:Destroy()
		BodyPosition = nil
	end
	if BodyGyro then
		BodyGyro:Destroy()
		BodyGyro = nil
	end

	local Char = LocalPlayer.Character
	if Char then
		local Hum = Char:FindFirstChildOfClass("Humanoid")
		if Hum then
			Hum.PlatformStand = false
			Hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
		for _, part in ipairs(Char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Massless = false
				if part.Name == "Torso" or part.Name == "Head" or part.Name == "HumanoidRootPart" then
					part.CanCollide = true
				end
			end
		end
	end
end

-- Main Tripped Face-Up, Noclip, Prediction & Near-Float Loop
local function StartScript()
	CleanUp()

	local Char = LocalPlayer.Character
	if not Char then return end
	local Root = Char:FindFirstChild("HumanoidRootPart")
	local Hum = Char:FindFirstChildOfClass("Humanoid")
	if not Root or not Hum then return end

	local Animator = Hum:FindFirstChildOfClass("Animator")
	if Animator then
		for _, track in ipairs(Animator:GetPlayingAnimationTracks()) do
			track:Stop()
		end
	end

	Hum:ChangeState(Enum.HumanoidStateType.FallingDown)
	Hum.PlatformStand = true

	BodyPosition = Instance.new("BodyPosition")
	BodyPosition.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
	BodyPosition.P = 8000
	BodyPosition.D = 1200
	BodyPosition.Position = Root.Position
	BodyPosition.Parent = Root

	BodyGyro = Instance.new("BodyGyro")
	BodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
	BodyGyro.P = 50000
	BodyGyro.D = 500
	BodyGyro.CFrame = CFrame.new(Root.Position) * CFrame.Angles(math.rad(90), 0, 0)
	BodyGyro.Parent = Root

	Connection = RunService.Stepped:Connect(function()
		if not IsEnabled then return end

		local MyChar = LocalPlayer.Character
		local MyRoot = MyChar and MyChar:FindFirstChild("HumanoidRootPart")
		local MyHum = MyChar and MyChar:FindFirstChildOfClass("Humanoid")

		if not MyRoot or not MyHum or not SelectedPlayer or not SelectedPlayer.Character then return end
		local TargetRoot = SelectedPlayer.Character:FindFirstChild("HumanoidRootPart")

		MyHum.PlatformStand = true
		MyHum:ChangeState(Enum.HumanoidStateType.Physics)

		local MyAnim = MyHum:FindFirstChildOfClass("Animator")
		if MyAnim then
			for _, track in ipairs(MyAnim:GetPlayingAnimationTracks()) do
				track:Stop()
			end
		end

		for _, part in ipairs(MyChar:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
				part.Massless = true
			end
		end

		if TargetRoot then
			local TargetVelocity = TargetRoot.AssemblyLinearVelocity
			local PredictedPos = TargetRoot.Position + (TargetVelocity * PredictionAmount)
			local FlatOrientation = CFrame.Angles(math.rad(90), 0, 0)

			local HorizontalDist = (Vector3.new(MyRoot.Position.X, 0, MyRoot.Position.Z) - Vector3.new(TargetRoot.Position.X, 0, TargetRoot.Position.Z)).Magnitude

			if HorizontalDist > NearRadius then
				local GroundPos = PredictedPos + Vector3.new(0, GroundDepth, 0)
				MyRoot.CFrame = CFrame.new(GroundPos) * FlatOrientation
				MyRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
				if BodyPosition then
					BodyPosition.Position = GroundPos
				end
			else
				local FloatPos = PredictedPos + Vector3.new(0, FloatUpHeight, 0)
				if BodyPosition then
					BodyPosition.Position = FloatPos
				end
			end

			if BodyGyro then
				BodyGyro.CFrame = CFrame.new(MyRoot.Position) * FlatOrientation
			end
		end
	end)
end

-- Toggle On/Off
ToggleBtn.MouseButton1Click:Connect(function()
	IsEnabled = not IsEnabled
	if IsEnabled then
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 170, 80)
		ToggleBtn.Text = "ON"
		StartScript()
	else
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
		ToggleBtn.Text = "OFF"
		CleanUp()
	end
end)

-- Respawn Support
LocalPlayer.CharacterAdded:Connect(function()
	if IsEnabled then
		task.wait(0.5)
		StartScript()
	end
end)
