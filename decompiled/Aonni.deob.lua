--[[ ==========================================================================
  Aonni -- clean decompilation

  Produced with  prostone4/Prometheus-Deobfuscator  (MIT, node 16+):
      node bin/pdeobf.js Aonni.luau.txt -o Aonni.deob.lua

  This is the real program. No register machine, no lookup tables, no cipher.
  Names recovered: moonAONNI, mainFrame, itemToggleButton, coinToggleButton,
  gymButton, finishButton, localPlayer, virtualInputManager, objectCache, ...

  Verified:
    * parses under Lua 5.1
    * compiles under Luau (Roblox) with no errors
    * RUNS TO COMPLETION against Roblox API stubs

  What it does: a Roblox "School" game auto-farm GUI.
    - Auto Item  -- walks to School.Item children, fires their ProximityPrompts
    - Auto Coin  -- same for School.Aozeni
    - Teleport: Gym -- snaps the HumanoidRootPart to a fixed CFrame
    - Auto Finish -- moves to a specific floor part under FinalGame.Generated

  Seeded random names from the deobfuscator (f1..f5, v1..v9) are left as-is;
  everything the payload itself named is intact.
========================================================================== ]]

local runService = game:GetService("RunService")
local virtualInputManager = game:GetService("VirtualInputManager")
local coreGui = game:GetService("CoreGui")
local players = game:GetService("Players")

if not game:IsLoaded() then
  game.Loaded:Wait()
end

local localPlayer = players.LocalPlayer
local moonAONNI = Instance.new("ScreenGui")
local mainFrame = Instance.new("Frame")
local title = Instance.new("TextLabel")
local itemToggleButton = Instance.new("TextButton")
local coinToggleButton = Instance.new("TextButton")
local gymButton = Instance.new("TextButton")
local finishButton = Instance.new("TextButton")
local uiCorner = Instance.new("UICorner")
local color = Color3.fromRGB(15, 10, 20)
local color2 = Color3.fromRGB(140, 50, 255)
local color3 = Color3.fromRGB(80, 20, 30)
local color4 = Color3.fromRGB(20, 100, 80)

moonAONNI.Name = "🟣MOON AONNI🟣"
moonAONNI.Parent = coreGui

mainFrame.Name = "MainFrame"
mainFrame.Parent = moonAONNI
mainFrame.BackgroundColor3 = color
mainFrame.BackgroundTransparency = 0.55
mainFrame.Position = UDim2.new(0.5, -100, 0.5, -110)
mainFrame.Size = UDim2.new(0, 200, 0, 220)
mainFrame.Active = true
mainFrame.Draggable = true

uiCorner.Parent = mainFrame

local uiStroke = Instance.new("UIStroke")
uiStroke.Parent = mainFrame
uiStroke.Color = color2
uiStroke.Thickness = 1.5
uiStroke.Transparency = 0.2

title.Name = "Title"
title.Parent = mainFrame
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, 0, 0, 30)
title.Font = Enum.Font.GothamBold
title.Text = "🟣MOON AONNI🟣"
title.TextColor3 = Color3.fromRGB(230, 200, 255)
title.TextSize = 15

local function f1(parent)
  local uiStroke2 = Instance.new("UIStroke")
  uiStroke2.Parent = parent
  uiStroke2.Color = color2
  uiStroke2.Thickness = 1
  uiStroke2.Transparency = 0.5
end

itemToggleButton.Name = "ItemToggleButton"
itemToggleButton.Parent = mainFrame
itemToggleButton.BackgroundColor3 = color3
itemToggleButton.BackgroundTransparency = 0.55
itemToggleButton.Position = UDim2.new(0.1, 0, 0.2, 0)
itemToggleButton.Size = UDim2.new(0.8, 0, 0, 30)
itemToggleButton.Font = Enum.Font.GothamBold
itemToggleButton.Text = "Auto Item: OFF"
itemToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
itemToggleButton.TextSize = 14

Instance.new("UICorner").Parent = itemToggleButton
f1(itemToggleButton)

coinToggleButton.Name = "CoinToggleButton"
coinToggleButton.Parent = mainFrame
coinToggleButton.BackgroundColor3 = color3
coinToggleButton.BackgroundTransparency = 0.55
coinToggleButton.Position = UDim2.new(0.1, 0, 0.4, 0)
coinToggleButton.Size = UDim2.new(0.8, 0, 0, 30)
coinToggleButton.Font = Enum.Font.GothamBold
coinToggleButton.Text = "Auto Coin: OFF"
coinToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
coinToggleButton.TextSize = 14

Instance.new("UICorner").Parent = coinToggleButton
f1(coinToggleButton)

gymButton.Name = "GymButton"
gymButton.Parent = mainFrame
gymButton.BackgroundColor3 = Color3.fromRGB(80, 40, 100)
gymButton.BackgroundTransparency = 0.55
gymButton.Position = UDim2.new(0.1, 0, 0.6, 0)
gymButton.Size = UDim2.new(0.8, 0, 0, 30)
gymButton.Font = Enum.Font.GothamBold
gymButton.Text = "Teleport: Gym"
gymButton.TextColor3 = Color3.fromRGB(200, 220, 255)
gymButton.TextSize = 14

Instance.new("UICorner").Parent = gymButton
f1(gymButton)

finishButton.Name = "FinishButton"
finishButton.Parent = mainFrame
finishButton.BackgroundColor3 = color3
finishButton.BackgroundTransparency = 0.55
finishButton.Position = UDim2.new(0.1, 0, 0.8, 0)
finishButton.Size = UDim2.new(0.8, 0, 0, 30)
finishButton.Font = Enum.Font.GothamBold
finishButton.Text = "Auto Finish: OFF"
finishButton.TextColor3 = Color3.fromRGB(200, 220, 255)
finishButton.TextSize = 14

Instance.new("UICorner").Parent = finishButton
f1(finishButton)
local v1 = false
local v2 = false
local v3 = false
local v4 = false
local f2

local function f3()
  while v3 do
    pcall(function()
      local v5 = f2()

      if not v5 then
        return
      else
        local objectCache = workspace:FindFirstChild("FinalGame")
          and workspace.FinalGame:FindFirstChild("Generated")
          and workspace.FinalGame.Generated:FindFirstChild("ObjectCache")

        if objectCache then
          local v6 = objectCache:GetChildren()[31]

          if v6 then
            local meshesTwistedCorridorFloor0031 = v6:FindFirstChild("Meshes/twistedCorridor_Floor.003 (1)")

            if meshesTwistedCorridorFloor0031 then
              v5.CFrame = meshesTwistedCorridorFloor0031.CFrame + Vector3.new(0, 3, 0)
            end
          end
        end

        return
      end
    end)

    task.wait(0.05)
  end
end

local function f4()
  local currentCamera = workspace.CurrentCamera

  while v1 do
    pcall(function()
      local v7 = f2()

      if not v7 then
        return
      else
        local item = workspace.School:FindFirstChild("Item")

        if item then
          for key, value in pairs(item:GetChildren()) do
            if not v1 then
              break
            else
              local findFirstChildWhichIsA = value:FindFirstChildWhichIsA(
                "ProximityPrompt", true
              )

              local basePart = value:IsA("BasePart") and value
                or value:FindFirstChildWhichIsA("BasePart", true)

              local dangerZonePart = nil

              if value.Name == "Book" then
                dangerZonePart = workspace.School.Hallway.ClassRooms:GetChildren()[4].ClassRoomLibrary.TableAndChair.Table:GetChildren()[3]:FindFirstChild("DangerZonePart")
              elseif value.Name == "Flask" then
                dangerZonePart = workspace.School.Hallway.ClassRooms:GetChildren()[3].ClassRoomScience.Tables.ScienceTable_Student:FindFirstChild("DangerZonePart")
              elseif value.Name == "Dumbbell" and not v4 then
                dangerZonePart = workspace.School.Hallway.ClassRooms:GetChildren()[3].ClassRoomScience.Tables.ScienceTable_Student:FindFirstChild("DangerZonePart")
              elseif value.Name == "Doll" then
                local cframe = v7.CFrame
                dangerZonePart = { CFrame = cframe, Position = cframe.Position }
              end

              if basePart and findFirstChildWhichIsA and dangerZonePart then
                v7.CFrame = basePart.CFrame
                task.wait(0.2)

                currentCamera.CFrame = CFrame.lookAt(
                  currentCamera.CFrame.Position, basePart.Position
                )

                task.wait(0.1)
                findFirstChildWhichIsA.HoldDuration = 0

                if fireproximityprompt then
                  fireproximityprompt(findFirstChildWhichIsA, 1, true)
                end

                virtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                virtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)

                task.wait(0.1)

                virtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                virtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)

                task.wait(0.5)
                v7.CFrame = dangerZonePart.CFrame
                task.wait(0.2)

                currentCamera.CFrame = CFrame.lookAt(
                  currentCamera.CFrame.Position, dangerZonePart.Position
                )

                task.wait(0.5)

                if value.Name == "Dumbbell" then
                  v4 = true
                end

                break
              end
            end
          end
        end

        return
      end
    end)

    task.wait(0.1)
  end
end

function f2()
  local character = localPlayer.Character

  if character and character:FindFirstChild("HumanoidRootPart") then
    return character.HumanoidRootPart
  end

  return nil
end

local function f5()
  local currentCamera2 = workspace.CurrentCamera

  while v2 do
    pcall(function()
      local v8 = f2()

      if not v8 then
        return
      else
        local aozeni = workspace.School:FindFirstChild("Aozeni")

        if aozeni then
          for key2, value2 in pairs(aozeni:GetChildren()) do
            if not v2 then
              break
            else
              local findFirstChildWhichIsA2 = value2:FindFirstChildWhichIsA(
                "ProximityPrompt", true
              )

              local basePart2 = value2:IsA("BasePart") and value2
                or value2:FindFirstChildWhichIsA("BasePart", true)

              if findFirstChildWhichIsA2 and basePart2 then
                v8.CFrame = basePart2.CFrame
                task.wait(0.1)

                currentCamera2.CFrame = CFrame.lookAt(
                  currentCamera2.CFrame.Position, basePart2.Position
                )

                task.wait(0.05)
                findFirstChildWhichIsA2.HoldDuration = 0

                if fireproximityprompt then
                  fireproximityprompt(findFirstChildWhichIsA2, 1, true)
                end

                virtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.05)
                virtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
              end
            end
          end
        end

        return
      end
    end)

    task.wait(0.1)
  end
end

itemToggleButton.MouseButton1Click:Connect(function()
  v1 = not v1

  if v1 then
    itemToggleButton.Text = "Auto Item: ON"
    itemToggleButton.BackgroundColor3 = color4
    task.spawn(f4)
  else
    itemToggleButton.Text = "Auto Item: OFF"
    itemToggleButton.BackgroundColor3 = color3
  end
end)

coinToggleButton.MouseButton1Click:Connect(function()
  v2 = not v2

  if v2 then
    coinToggleButton.Text = "Auto Coin: ON"
    coinToggleButton.BackgroundColor3 = color4
    task.spawn(f5)
  else
    coinToggleButton.Text = "Auto Coin: OFF"
    coinToggleButton.BackgroundColor3 = color3
  end
end)

gymButton.MouseButton1Click:Connect(function()
  local v9 = f2()

  if v9 then
    v9.CFrame = CFrame.new(-174.623825, 76.471405, -377.648895)
  end
end)

finishButton.MouseButton1Click:Connect(function()
  v3 = not v3

  if v3 then
    finishButton.Text = "Auto Finish: ON"
    finishButton.BackgroundColor3 = color4
    task.spawn(f3)
  else
    finishButton.Text = "Auto Finish: OFF"
    finishButton.BackgroundColor3 = color3
  end
end)
