-- Deobfuscated MoonSec V3 script (SNOWBANK SCRIPTS v1.3.1)
-- Rebuilt from the VM descriptor by the pipeline in pipeline/, then
-- beautified: comments/parentheses normalized, round-trip verified.
_, Moonsec, Discord = 'discord.gg/gQEH2uZxUk', nil, nil
secureEquals = function(l_50_0, l_50_1)
    local l_50_5, l_50_6 = nil
    l_50_5 = 0
    local l_50_2, l_50_7 = nil
    l_50_6 = 0
    do
        local l_50_3, l_50_8 = nil
        l_50_2 = pcall
        l_50_7 = function()
            l_50_2 = #l_50_0
            l_50_3 = #l_50_1
        end
        l_50_2(l_50_7)
        if l_50_0 == l_50_1 and l_50_0 == l_50_1 and l_50_1 == l_50_0 then
            l_50_2 = l_50_5 - l_50_6
            l_50_7 = l_50_6 - l_50_5
            if l_50_2 == l_50_7 then
                l_50_2 = l_50_5 - l_50_6
                l_50_7 = l_50_6 - l_50_5
            end
        end
        l_50_2 = l_50_2 == l_50_7
    end
end
local l_0_0 = {}
stringCache = {}
if _ ~= "discord.gg/gQEH2uZxUk" then
    return
end
decodeString = function(l_18_0, l_18_1, l_18_2)
    local l_18_9, l_18_10, l_18_11 = nil
    l_18_9 = stringCache
    l_18_9 = l_18_9[l_18_1]
    if l_18_9 then
        l_18_9 = stringCache
        l_18_9 = l_18_9[l_18_1]
        return l_18_9
    end
    l_18_9 = 1
    local l_18_3, l_18_12 = nil
    l_18_10 = ""
    do
        local l_18_4, l_18_13 = nil
        l_18_11 = 1
        l_18_3 = #l_18_0
        l_18_12 = 1
        for l_18_4 = l_18_11, l_18_3, l_18_12 do
            local l_18_5, l_18_6, l_18_7, l_18_8 = nil
            l_18_13 = l_18_10
            l_18_5 = string
            l_18_5 = l_18_5.char
            l_18_6, l_18_7 = l_18_0.sub, l_18_0
            l_18_8 = l_18_4
            l_18_6 = l_18_6(l_18_7, l_18_8, l_18_4)
            l_18_6, l_18_7 = l_18_6.byte, l_18_6
            l_18_6 = l_18_6(l_18_7)
            l_18_6 = l_18_6 + l_18_9
            l_18_6 = l_18_6 % 256
            l_18_5 = l_18_5(l_18_6)
            l_18_10 = l_18_13 .. l_18_5
            l_18_13 = l_18_9 + l_18_2
            l_18_9 = l_18_13 % 256
        end
        stringCache[l_18_1] = l_18_10
    end
end
do
    queueOnTeleport = syn and syn.queue_on_teleport or queue_on_teleport or fluxus and fluxus.queue_on_teleport
    game.Players.LocalPlayer.OnTeleport:Connect(function(l_2_0)
        if l_2_0 == Enum.TeleportState.Started and queueOnTeleport then
            queueOnTeleport("loadstring(game:HttpGet(\'https://raw.githubusercontent.com/XCD7/x/main/x\'))()")
        end
    end)
    local l_0_4 = nil
    local l_0_5 = Instance.new("ScreenGui")
    local l_0_6 = Instance.new("TextLabel")
    local l_0_7 = Instance.new("TextLabel")
    local l_0_8 = Instance.new("TextButton")
    local l_0_9 = Instance.new("UIAspectRatioConstraint")
    local l_0_10 = Instance.new("Frame")
    local l_0_11 = Instance.new("Frame")
    local l_0_12 = Instance.new("TextLabel")
    local l_0_13 = Instance.new("Frame")
    local l_0_14 = Instance.new("UIListLayout")
    local l_0_15 = Instance.new("TextButton")
    local l_0_16 = Instance.new("TextButton")
    local l_0_17 = Instance.new("TextButton")
    local l_0_18 = Instance.new("TextButton")
    local l_0_19 = Instance.new("TextButton")
    local l_0_20 = Instance.new("TextButton")
    local l_0_21 = Instance.new("TextButton")
    local l_0_22 = Instance.new("TextButton")
    local l_0_23 = Instance.new("TextButton")
    local l_0_24 = Instance.new("TextButton")
    local l_0_25 = Instance.new("TextButton")
    local l_0_26 = Instance.new("TextButton")
    local l_0_27 = Instance.new("TextButton")
    local l_0_28 = Instance.new("Frame")
    local l_0_29 = Instance.new("TextLabel")
    local l_0_30 = Instance.new("Frame")
    local l_0_31 = Instance.new("UIListLayout")
    local l_0_32 = Instance.new("TextButton")
    local l_0_33 = Instance.new("TextButton")
    local l_0_34 = Instance.new("TextButton")
    local l_0_35 = Instance.new("TextButton")
    local l_0_36 = Instance.new("TextBox")
    local l_0_37 = Instance.new("Frame")
    local l_0_38 = Instance.new("TextLabel")
    local l_0_39 = Instance.new("Frame")
    local l_0_40 = Instance.new("UIListLayout")
    local l_0_41 = Instance.new("TextButton")
    local l_0_42 = Instance.new("TextButton")
    local l_0_43 = Instance.new("TextButton")
    local l_0_44 = Instance.new("TextButton")
    local l_0_45 = Instance.new("TextButton")
    local l_0_46 = Instance.new("TextButton")
    local l_0_47 = Instance.new("TextButton")
    local l_0_48 = Instance.new("TextButton")
    local l_0_49 = Instance.new("TextButton")
    local l_0_50 = Instance.new("TextButton")
    local l_0_51 = Instance.new("Frame")
    local l_0_52 = Instance.new("TextLabel")
    local l_0_53 = Instance.new("Frame")
    local l_0_54 = Instance.new("UIListLayout")
    local l_0_55 = Instance.new("Frame")
    local l_0_56 = Instance.new("TextLabel")
    local l_0_57 = Instance.new("Frame")
    local l_0_58 = Instance.new("UIListLayout")
    local l_0_59 = Instance.new("TextButton")
    local l_0_60 = Instance.new("TextButton")
    local l_0_61 = Instance.new("TextButton")
    local l_0_62 = Instance.new("TextButton")
    local l_0_63 = Instance.new("TextButton")
    local l_0_64 = Instance.new("TextButton")
    local l_0_65 = Instance.new("TextButton")
    local l_0_66 = Instance.new("TextButton")
    local l_0_67 = Instance.new("TextButton")
    local l_0_68 = Instance.new("TextButton")
    local l_0_69 = Instance.new("TextButton")
    local l_0_70 = Instance.new("TextButton")
    local l_0_71 = Instance.new("TextButton")
    local l_0_72 = Instance.new("TextButton")
    local l_0_73 = Instance.new("Frame")
    local l_0_74 = Instance.new("TextLabel")
    local l_0_75 = Instance.new("Frame")
    local l_0_76 = Instance.new("UIListLayout")
    local l_0_77 = Instance.new("TextButton")
    local l_0_78 = Instance.new("TextButton")
    local l_0_79 = Instance.new("TextButton")
    local l_0_80 = Instance.new("TextButton")
    local l_0_81 = Instance.new("TextButton")
    local l_0_82 = Instance.new("TextButton")
    local l_0_83 = Instance.new("TextButton")
    local l_0_84 = Instance.new("TextButton")
    local l_0_85 = Instance.new("TextButton")
    local l_0_86 = Instance.new("TextButton")
    local l_0_87 = Instance.new("UIListLayout")
    local l_0_88 = Instance.new("Frame")
    local l_0_89 = Instance.new("TextLabel")
    local l_0_90 = Instance.new("UITextSizeConstraint")
    local l_0_91 = Instance.new("TextLabel")
    local l_0_92 = Instance.new("UITextSizeConstraint")
    local l_0_93 = Instance.new("TextButton")
    local l_0_94 = Instance.new("UITextSizeConstraint")
    local l_0_95 = Instance.new("Frame")
    local l_0_96 = Instance.new("TextLabel")
    local l_0_97 = Instance.new("UITextSizeConstraint")
    local l_0_98 = Instance.new("TextLabel")
    local l_0_99 = Instance.new("UITextSizeConstraint")
    local l_0_100 = Instance.new("TextButton")
    Instance.new("UITextSizeConstraint").Parent = l_0_100
    Instance.new("UITextSizeConstraint").MaxTextSize = 34
    ;(coroutine.wrap(function()
        local l_34_0 = Instance.new("LocalScript", l_0_5)
        en = true
        uis = game:GetService("UserInputService")
        gui = l_34_0.Parent
        uis.InputBegan:Connect(function(l_35_0)
            if l_35_0.KeyCode == Enum.KeyCode.X then
                en = not en
                if en == true then
                    gui.Enabled = false
                end
                if en == false then
                    gui.Enabled = true
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_42_0 = Instance.new("LocalScript", l_0_16)
        l_42_0.Parent.MouseButton1Click:Connect(function()
            for l_43_3, l_43_4 in ipairs(workspace:GetDescendants()) do
                if l_43_4:FindFirstChild("xrayed") then
                    l_43_4.Transparency = 0
                end
                if l_43_4:IsA("BasePart") and l_43_4.Transparency == 0.789 then
                    l_43_4.Transparency = 0
                end
                if l_43_4:IsA("MeshPart") and l_43_4.Transparency == 0.789 then
                    l_43_4.Transparency = 0
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_7_0 = Instance.new("LocalScript", l_0_15)
        l_7_0.Parent.MouseButton1Click:Connect(function()
            for l_8_3, l_8_4 in ipairs(workspace:GetDescendants()) do
                if l_8_4:IsA("BasePart") and l_8_4.Transparency == 0 then
                    l_8_4.Transparency = 0.789
                    s = Instance.new("BoolValue")
                    s.Name = "xrayed"
                    s.Parent = l_8_4
                end
                if l_8_4:IsA("MeshPart") and l_8_4.Transparency == 0 then
                    l_8_4.Transparency = 0.789
                    s = Instance.new("BoolValue")
                    s.Name = "xrayed"
                    s.Parent = l_8_4
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_20_0 = Instance.new("LocalScript", l_0_18)
        l_20_0.Parent.MouseButton1Click:Connect(function()
            game.Lighting.ClockTime = _G.defTime
            game.Lighting.Brightness = _G.defBright
            game.Lighting:WaitForChild("Atmosphere").Density = _G.defDensity
            game.Lighting.GlobalShadows = true
            for l_21_3, l_21_4 in ipairs(workspace:GetDescendants()) do
                if l_21_4:FindFirstChild("fullbright") then
                    l_21_4.CastShadow = true
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_13_0 = Instance.new("LocalScript", l_0_17)
        _G.defTime = game.Lighting.ClockTime
        _G.defBright = game.Lighting.Brightness
        _G.defDensity = game.Lighting:WaitForChild("Atmosphere").Density
        l_13_0.Parent.MouseButton1Click:Connect(function()
            game.Lighting.ClockTime = 12
            game.Lighting.GlobalShadows = false
            for l_14_3, l_14_4 in ipairs(workspace:GetDescendants()) do
                if l_14_4:IsA("BasePart") then
                    l_14_3 = Instance.new("ObjectValue")
                    l_14_3.Name = "fullbright"
                    l_14_3.Parent = l_14_4
                    l_14_4.CastShadow = false
                end
            end
            game.Lighting.Brightness = 3
            game.Lighting:WaitForChild("Atmosphere").Density = 0
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_21_0 = Instance.new("LocalScript", l_0_19)
        l_21_0.Parent.MouseButton1Click:Connect(function()
            for l_22_3, l_22_4 in ipairs(workspace:GetDescendants()) do
                if l_22_4.ClassName == "Texture" then
                    l_22_4:Destroy()
                end
                if l_22_4.ClassName == "SurfaceAppearence" then
                    l_22_4:Destroy()
                end
                if l_22_4.ClassName == "SpecialMesh" then
                    l_22_4.TextureId = ""
                end
                if l_22_4.ClassName == "MeshPart" then
                    l_22_4.TextureID = ""
                end
                if l_22_4:IsA("BasePart") then
                    l_22_4.Material = Enum.Material.SmoothPlastic
                end
            end
            game.Lighting.GlobalShadows = false
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_35_0 = Instance.new("LocalScript", l_0_20)
        l_35_0.Parent.MouseButton1Click:Connect(function()
            do
                local l_36_0 = game:GetService("MessageBusService")
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_14_0 = Instance.new("LocalScript", l_0_23)
        l_14_0.Parent.MouseButton1Click:Connect(function()
            for l_15_3, l_15_4 in ipairs(workspace:GetDescendants()) do
                if l_15_4.Name == "KeyESP" then
                    l_15_4:Destroy()
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_32_0 = Instance.new("LocalScript", l_0_22)
        ckeyesp = function(l_34_0)
            local l_34_1 = Instance.new("BillboardGui")
            local l_34_2 = Instance.new("ImageLabel")
            l_34_1.Name = "KeyESP"
            l_34_1.Parent = l_34_0
            l_34_1.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            l_34_1.Active = true
            l_34_1.AlwaysOnTop = true
            l_34_1.LightInfluence = 1
            l_34_1.Size = UDim2.new(7, 0, 7, 0)
            l_34_2.Parent = l_34_1
            l_34_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_34_2.BackgroundTransparency = 1
            l_34_2.Size = UDim2.new(1, 0, 1, 0)
            l_34_2.Image = "rbxassetid://8418495934"
        end
        l_32_0.Parent.MouseButton1Click:Connect(function()
            for l_33_3, l_33_4 in ipairs(workspace:GetDescendants()) do
                if l_33_4.Name == "key" then
                    ckeyesp(l_33_4)
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_10_0 = Instance.new("LocalScript", l_0_25)
        l_10_0.Parent.MouseButton1Click:Connect(function()
            for l_11_3, l_11_4 in ipairs(game.Players.LocalPlayer.PlayerGui:GetDescendants()) do
                if l_11_4.Name == "buttonESP" then
                    l_11_4:Destroy()
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_11_0 = Instance.new("LocalScript", l_0_24)
        cbuttonESP = function(l_13_0)
            local l_13_1 = Instance.new("BillboardGui")
            local l_13_2 = Instance.new("Frame")
            local l_13_3 = Instance.new("TextLabel")
            local l_13_4 = Instance.new("TextLabel")
            l_13_1.Name = "buttonESP"
            l_13_1.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
            l_13_1.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            l_13_1.Active = true
            l_13_1.Adornee = l_13_0
            l_13_1.AlwaysOnTop = true
            l_13_1.LightInfluence = 1
            l_13_1.Size = UDim2.new(7, 0, 7, 0)
            l_13_2.Name = "Box"
            l_13_2.Parent = l_13_1
            l_13_2.AnchorPoint = Vector2.new(0.5, 0.5)
            l_13_2.BackgroundColor3 = Color3.fromRGB(6, 255, 106)
            l_13_2.BackgroundTransparency = 0.25
            l_13_2.Position = UDim2.new(0.5, 0, 0.5, 0)
            l_13_2.Size = UDim2.new(0.25, 0, 0.25, 0)
            l_13_3.Name = "Distance"
            l_13_3.Parent = l_13_1
            l_13_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_13_3.BackgroundTransparency = 1
            l_13_3.Size = UDim2.new(1, 0, 0.25, 0)
            l_13_3.Font = Enum.Font.RobotoMono
            l_13_3.Text = "err"
            l_13_3.TextColor3 = Color3.fromRGB(6, 255, 106)
            l_13_3.TextScaled = true
            l_13_3.TextSize = 10
            l_13_3.TextStrokeTransparency = 0.25
            l_13_3.TextWrapped = true
            l_13_4.Name = "iName"
            l_13_4.Parent = l_13_1
            l_13_4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_13_4.BackgroundTransparency = 1
            l_13_4.Position = UDim2.new(0, 0, 0.699999988, 0)
            l_13_4.Size = UDim2.new(1, 0, 0.25, 0)
            l_13_4.Font = Enum.Font.RobotoMono
            l_13_4.Text = l_13_0.Name
            l_13_4.TextColor3 = Color3.fromRGB(6, 255, 106)
            l_13_4.TextScaled = true
            l_13_4.TextSize = 10
            l_13_4.TextStrokeTransparency = 0.25
            l_13_4.TextWrapped = true
            do
                (coroutine.wrap(function()
                    local l_14_0 = Instance.new("LocalScript", l_13_3)
                    local l_14_1 = l_14_0.Parent.Parent.Adornee
                    wait(0.1)
                    while 1 do
                        wait(0.1)
                        l_14_0.Parent.Text = math.ceil((game.Players.LocalPlayer.Character.HumanoidRootPart.Position - l_14_1.Position).Magnitude) .. " studs"
                        l_14_0.Parent.Parent.iName.Text = l_14_1.Name
                    end
                end))()
            end
        end
        l_11_0.Parent.MouseButton1Click:Connect(function()
            for l_12_3, l_12_4 in ipairs(workspace:GetDescendants()) do
                if l_12_4.ClassName == "MeshPart" and l_12_4.Name == "button" then
                    cbuttonESP(l_12_4)
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_19_0 = Instance.new("LocalScript", l_0_27)
        l_19_0.Parent.MouseButton1Click:Connect(function()
            for l_20_3, l_20_4 in ipairs(game.Players.LocalPlayer.PlayerGui:GetDescendants()) do
                if l_20_4.Name == "intESP" then
                    l_20_4:Destroy()
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_49_0 = Instance.new("LocalScript", l_0_26)
        cintesp = function(l_51_0)
            local l_51_1 = Instance.new("BillboardGui")
            local l_51_2 = Instance.new("Frame")
            local l_51_3 = Instance.new("TextLabel")
            local l_51_4 = Instance.new("TextLabel")
            l_51_1.Name = "intESP"
            l_51_1.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
            l_51_1.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            l_51_1.Active = true
            l_51_1.Adornee = l_51_0
            l_51_1.AlwaysOnTop = true
            l_51_1.LightInfluence = 1
            l_51_1.Size = UDim2.new(7, 0, 7, 0)
            l_51_2.Name = "Box"
            l_51_2.Parent = l_51_1
            l_51_2.AnchorPoint = Vector2.new(0.5, 0.5)
            l_51_2.BackgroundColor3 = Color3.fromRGB(190, 85, 255)
            l_51_2.BackgroundTransparency = 0.25
            l_51_2.Position = UDim2.new(0.5, 0, 0.5, 0)
            l_51_2.Size = UDim2.new(0.25, 0, 0.25, 0)
            l_51_3.Name = "Distance"
            l_51_3.Parent = l_51_1
            l_51_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_51_3.BackgroundTransparency = 1
            l_51_3.Size = UDim2.new(1, 0, 0.25, 0)
            l_51_3.Font = Enum.Font.RobotoMono
            l_51_3.Text = "err"
            l_51_3.TextColor3 = Color3.fromRGB(190, 85, 255)
            l_51_3.TextScaled = true
            l_51_3.TextSize = 10
            l_51_3.TextStrokeTransparency = 0.25
            l_51_3.TextWrapped = true
            l_51_4.Name = "iName"
            l_51_4.Parent = l_51_1
            l_51_4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_51_4.BackgroundTransparency = 1
            l_51_4.Position = UDim2.new(0, 0, 0.699999988, 0)
            l_51_4.Size = UDim2.new(1, 0, 0.25, 0)
            l_51_4.Font = Enum.Font.RobotoMono
            l_51_4.Text = l_51_0.Name
            l_51_4.TextColor3 = Color3.fromRGB(190, 85, 255)
            l_51_4.TextScaled = true
            l_51_4.TextSize = 10
            l_51_4.TextStrokeTransparency = 0.25
            l_51_4.TextWrapped = true
            do
                (coroutine.wrap(function()
                    local l_52_0 = Instance.new("LocalScript", l_51_3)
                    local l_52_1 = l_52_0.Parent.Parent.Adornee
                    wait(0.1)
                    while 1 do
                        wait(0.1)
                        l_52_0.Parent.Text = math.ceil((game.Players.LocalPlayer.Character.HumanoidRootPart.Position - l_52_1.Position).Magnitude) .. " studs"
                        l_52_0.Parent.Parent.iName.Text = l_52_1.Name
                    end
                end))()
            end
        end
        l_49_0.Parent.MouseButton1Click:Connect(function()
            for l_50_3, l_50_4 in ipairs(workspace.Ignored.Interacts:GetChildren()) do
                cintesp(l_50_4)
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_27_0 = Instance.new("LocalScript", l_0_32)
        l_27_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            plr.isDev.Value = true
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_25_0 = Instance.new("LocalScript", l_0_35)
        l_25_0.Parent.MouseButton1Click:Connect(function()
            room_name = l_25_0.Parent.TextBox.Text
            v = Instance.new("ObjectValue")
            p = game.Players.LocalPlayer
            v.Value = p
            v.Name = p.Name
            v.Parent = game.ReplicatedStorage.Rooms[room_name].players
            game.Players.LocalPlayer:FindFirstChild("inLobby").Value = true
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_40_0 = Instance.new("LocalScript", l_0_42)
        l_40_0.Parent.MouseButton1Click:Connect(function()
            _G.infstamina = false
            game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 10
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_52_0 = Instance.new("LocalScript", l_0_41)
        _G.infstamina = false
        l_52_0.Parent.MouseButton1Click:Connect(function()
            _G.infstamina = true
            while 1 do
                wait(1e-8)
                if _G.infstamina == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.infstamina == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.infstamina == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.infstamina == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.infstamina == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.infstamina == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_41_0 = Instance.new("LocalScript", l_0_44)
        l_41_0.Parent.MouseButton1Click:Connect(function()
            _G.inflives = false
            game.Players.LocalPlayer.data.lives.Value = 4
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_16_0 = Instance.new("LocalScript", l_0_43)
        _G.inflives = false
        l_16_0.Parent.MouseButton1Click:Connect(function()
            _G.inflives = true
            game:GetService("RunService").Stepped:Connect(function()
                if _G.inflives == true then
                    game.Players.LocalPlayer.data.lives.Value = 900000
                end
            end)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_4_0 = Instance.new("LocalScript", l_0_46)
        l_4_0.Parent.MouseButton1Click:Connect(function()
            _G.noclip = false
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_47_0 = Instance.new("LocalScript", l_0_45)
        _G.noclip = false
        l_47_0.Parent.MouseButton1Click:Connect(function()
            _G.noclip = true
            game:GetService("RunService").Stepped:Connect(function()
                if _G.noclip == true then
                    local l_49_0 = game.Players.LocalPlayer.Character
                    for l_49_4, l_49_5 in ipairs(l_49_0:GetDescendants()) do
                        if l_49_5:IsA("BasePart") and l_49_5.CanCollide == true then
                            l_49_5.CanCollide = false
                        end
                    end
                end
            end)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_45_0 = Instance.new("LocalScript", l_0_48)
        l_45_0.Parent.MouseButton1Click:Connect(function()
            game.Players.LocalPlayer.Character.Scripts.CameraScript.Disabled = false
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_1_0 = Instance.new("LocalScript", l_0_47)
        l_1_0.Parent.MouseButton1Click:Connect(function()
            game.Players.LocalPlayer.Character.Scripts.CameraScript.Disabled = true
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_30_0 = Instance.new("LocalScript", l_0_50)
        l_30_0.Parent.MouseButton1Click:Connect(function()
            _G.superspeed = false
            game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 10
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_53_0 = Instance.new("LocalScript", l_0_49)
        _G.superspeed = false
        l_53_0.Parent.MouseButton1Click:Connect(function()
            _G.superspeed = true
            while 1 do
                wait(1e-8)
                if _G.superspeed == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.superspeed == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.superspeed == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.superspeed == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.superspeed == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
            while 1 do
                wait(1e-8)
                if _G.superspeed == true then
                    game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = 75
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_46_0 = Instance.new("LocalScript", l_0_53)
        createCard = function(l_49_0)
            local l_49_1 = Instance.new("Frame")
            local l_49_2 = Instance.new("ImageLabel")
            local l_49_3 = Instance.new("TextLabel")
            local l_49_4 = Instance.new("TextButton")
            local l_49_5 = Instance.new("TextButton")
            local l_49_6 = Instance.new("TextButton")
            l_49_1.Name = l_49_0.Name
            l_49_1.Parent = l_46_0.Parent
            l_49_1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_49_1.BackgroundTransparency = 0.9
            l_49_1.Size = UDim2.new(0, 176, 0, 68)
            l_49_2.Name = "Avatar"
            l_49_2.Parent = l_49_1
            l_49_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_49_2.BackgroundTransparency = 0.8
            l_49_2.BorderSizePixel = 0
            l_49_2.Position = UDim2.new(0.0397727266, 0, 0.0882352963, 0)
            l_49_2.Size = UDim2.new(0, 55, 0, 55)
            local l_49_7 = game.Players
            l_49_2.Image = l_49_7:GetUserThumbnailAsync(l_49_7[l_49_0.Name].userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
            l_49_3.Name = "Username"
            l_49_3.Parent = l_49_1
            l_49_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_49_3.BackgroundTransparency = 1
            l_49_3.Position = UDim2.new(0.352272719, 0, 0.0882352963, 0)
            l_49_3.Size = UDim2.new(0, 114, 0, 14)
            l_49_3.Font = Enum.Font.SourceSans
            l_49_3.Text = l_49_0.Name
            l_49_3.TextColor3 = Color3.fromRGB(255, 255, 255)
            l_49_3.TextSize = 14
            l_49_4.Name = "Chams"
            l_49_4.Parent = l_49_1
            l_49_4.BackgroundColor3 = Color3.fromRGB(2, 209, 255)
            l_49_4.BorderSizePixel = 0
            l_49_4.Position = UDim2.new(0.388921916, 0, 0.382268906, 0)
            l_49_4.Size = UDim2.new(0, 54, 0, 18)
            l_49_4.Font = Enum.Font.SourceSansBold
            l_49_4.Text = "Chams"
            l_49_4.TextColor3 = Color3.fromRGB(255, 255, 255)
            l_49_4.TextSize = 14
            l_49_5.Name = "Dis"
            l_49_5.Parent = l_49_4
            l_49_5.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            l_49_5.BorderSizePixel = 0
            l_49_5.Position = UDim2.new(1, 0, 0, 0)
            l_49_5.Size = UDim2.new(0, 48, 0, 18)
            l_49_5.Font = Enum.Font.SourceSans
            l_49_5.Text = "Disable"
            l_49_5.TextColor3 = Color3.fromRGB(255, 255, 255)
            l_49_5.TextSize = 14
            l_49_6.Name = "Teleport"
            l_49_6.Parent = l_49_1
            l_49_6.BackgroundColor3 = Color3.fromRGB(2, 209, 255)
            l_49_6.BorderSizePixel = 0
            l_49_6.Position = UDim2.new(0.388921916, 0, 0.676386595, 0)
            l_49_6.Size = UDim2.new(0, 102, 0, 15)
            l_49_6.Font = Enum.Font.SourceSansBold
            l_49_6.Text = "Teleport To"
            l_49_6.TextColor3 = Color3.fromRGB(255, 255, 255)
            l_49_6.TextSize = 14
            l_49_6.MouseButton1Click:Connect(function()
                l = l_49_7.LocalPlayer
                c = l.Character
                root = c.HumanoidRootPart
                root.CFrame = CFrame.new(game.Players[l_49_0.Name].Character.HumanoidRootPart.Position)
            end)
            l_49_4.MouseButton1Click:Connect(function()
                local l_52_0 = Instance.new("SurfaceGui")
                local l_52_1 = Instance.new("Frame")
                l_52_0.Parent = game.Players[l_49_0.Name].Character.HumanoidRootPart
                l_52_0.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
                l_52_0.AlwaysOnTop = true
                l_52_0.LightInfluence = 1
                l_52_0.Name = "chamSurface"
                l_52_1.Parent = l_52_0
                l_52_1.BackgroundColor3 = Color3.fromRGB(164, 85, 255)
                l_52_1.Size = UDim2.new(1, 0, 1, 0)
                s2 = l_52_0:Clone()
                s2.Face = Enum.NormalId.Back
                s2.Parent = game.Players[l_49_0.Name].Character.HumanoidRootPart
                s3 = l_52_0:Clone()
                s3.Face = Enum.NormalId.Bottom
                s3.Parent = game.Players[l_49_0.Name].Character.HumanoidRootPart
                s4 = l_52_0:Clone()
                s4.Face = Enum.NormalId.Top
                s4.Parent = game.Players[l_49_0.Name].Character.HumanoidRootPart
                s5 = l_52_0:Clone()
                s5.Face = Enum.NormalId.Left
                s5.Parent = game.Players[l_49_0.Name].Character.HumanoidRootPart
                s6 = l_52_0:Clone()
                s6.Face = Enum.NormalId.Right
                s6.Parent = game.Players[l_49_0.Name].Character.HumanoidRootPart
            end)
            l_49_5.MouseButton1Click:Connect(function()
                for l_51_3, l_51_4 in ipairs(workspace:GetDescendants()) do
                    if l_51_4.Name == "chamSurface" then
                        l_51_4:Destroy()
                    end
                end
            end)
        end
        plrs = game.Players
        wait(15)
        for l_46_4, l_46_5 in ipairs(plrs:GetPlayers()) do
            createCard(l_46_5)
        end
        plrs.PlayerAdded:Connect(function(l_47_0)
            createCard(l_47_0)
        end)
        plrs.PlayerRemoving:Connect(function(l_48_0)
            if l_46_0.Parent:FindFirstChild(l_48_0.Name) then
                (l_46_0.Parent:FindFirstChild(l_48_0.Name)):Destroy()
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_37_0 = Instance.new("LocalScript", l_0_59)
        l_37_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(-902.343, 5.9408, -92.4671)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_28_0 = Instance.new("LocalScript", l_0_60)
        l_28_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(-794.5, -168.975, -1062.6)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_3_0 = Instance.new("LocalScript", l_0_61)
        l_3_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(-557.592, -300.091, -2535.85)
            wait(7)
            char.CFrame = CFrame.new(601.581, 7.67497, -108.453)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_17_0 = Instance.new("LocalScript", l_0_62)
        l_17_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(-2216.29, -49.1121, 558.435)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_6_0 = Instance.new("LocalScript", l_0_63)
        l_6_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(-609.965, 10.68, 3556.02)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_51_0 = Instance.new("LocalScript", l_0_64)
        l_51_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(2577.81, 3.55309, -2556.14)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_48_0 = Instance.new("LocalScript", l_0_66)
        l_48_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(1156.64, 1.93031, -2614.4)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_9_0 = Instance.new("LocalScript", l_0_70)
        l_9_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(-236.863, 7.9045, -810.835)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_8_0 = Instance.new("LocalScript", l_0_71)
        l_8_0.Parent.MouseButton1Click:Connect(function()
            plr = game.Players.LocalPlayer
            char = plr.Character.HumanoidRootPart
            char.CFrame = CFrame.new(-690.558, 7.90582, -333.851)
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_39_0 = Instance.new("LocalScript", l_0_78)
        l_39_0.Parent.MouseButton1Click:Connect(function()
            for l_40_3, l_40_4 in ipairs(game:GetDescendants()) do
                if l_40_4.Name == "entESP" then
                    l_40_4:Destroy()
                end
                if l_40_4.Name == "entBeam" then
                    l_40_4:Destroy()
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_5_0 = Instance.new("LocalScript", l_0_77)
        centesp = function(l_7_0)
            local l_7_1 = Instance.new("SurfaceGui")
            local l_7_2 = Instance.new("Frame")
            l_7_1.Parent = l_7_0.HumanoidRootPart
            l_7_1.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            l_7_1.AlwaysOnTop = true
            l_7_1.LightInfluence = 1
            l_7_1.Face = Enum.NormalId.Front
            l_7_1.Name = "entESP"
            l_7_1.ResetOnSpawn = false
            l_7_2.Parent = l_7_1
            l_7_2.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
            l_7_2.Size = UDim2.new(1, 0, 1, 0)
            local l_7_3 = Instance.new("BillboardGui")
            local l_7_4 = Instance.new("Frame")
            local l_7_5 = Instance.new("TextLabel")
            local l_7_6 = Instance.new("TextLabel")
            l_7_3.Name = "entESP"
            l_7_3.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
            l_7_3.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            l_7_3.Active = true
            l_7_3.Adornee = l_7_0
            l_7_3.AlwaysOnTop = true
            l_7_3.LightInfluence = 1
            l_7_3.Size = UDim2.new(7, 0, 7, 0)
            l_7_4.Name = "Box"
            l_7_4.Parent = nil
            l_7_4.AnchorPoint = Vector2.new(0.5, 0.5)
            l_7_4.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
            l_7_4.BackgroundTransparency = 0.25
            l_7_4.Position = UDim2.new(0.5, 0, 0.5, 0)
            l_7_4.Size = UDim2.new(0.25, 0, 0.25, 0)
            l_7_5.Name = "Distance"
            l_7_5.Parent = l_7_3
            l_7_5.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_7_5.BackgroundTransparency = 1
            l_7_5.Size = UDim2.new(1, 0, 0.25, 0)
            l_7_5.Font = Enum.Font.GothamBlack
            l_7_5.Text = "err"
            l_7_5.TextColor3 = Color3.fromRGB(255, 0, 0)
            l_7_5.TextScaled = true
            l_7_5.TextSize = 10
            l_7_5.TextStrokeTransparency = 0.25
            l_7_5.TextWrapped = true
            l_7_6.Name = "iName"
            l_7_6.Parent = l_7_3
            l_7_6.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            l_7_6.BackgroundTransparency = 1
            l_7_6.Position = UDim2.new(0, 0, 0.699999988, 0)
            l_7_6.Size = UDim2.new(1, 0, 0.25, 0)
            l_7_6.Font = Enum.Font.GothamBlack
            l_7_6.Text = l_7_0.Name
            l_7_6.TextColor3 = Color3.fromRGB(255, 0, 0)
            l_7_6.TextScaled = true
            l_7_6.TextSize = 10
            l_7_6.TextStrokeTransparency = 0.25
            l_7_6.TextWrapped = true
            do
                (coroutine.wrap(function()
                    local l_8_0 = Instance.new("LocalScript", l_7_5)
                    local l_8_1 = l_8_0.Parent.Parent.Adornee
                    wait(0.1)
                    while 1 do
                        wait(0.1)
                        l_8_0.Parent.Text = math.ceil((game.Players.LocalPlayer.Character.HumanoidRootPart.Position - l_8_1.HumanoidRootPart.Position).Magnitude) .. " studs"
                        l_8_0.Parent.Parent.iName.Text = l_8_1.Name
                    end
                end))()
            end
        end
        createBeam = function(l_8_0, l_8_1)
            local l_8_2 = Instance.new("Beam")
            local l_8_3 = Instance.new("Attachment")
            local l_8_4 = Instance.new("Attachment")
            l_8_2.Attachment0 = l_8_3
            l_8_2.Attachment1 = l_8_4
            l_8_2.Name = "entESP"
            l_8_2.Parent = l_8_0
            l_8_3.Parent = l_8_0
            l_8_4.Parent = l_8_1
            local l_8_5 = ColorSequence.new
            do
                local l_8_6 = {}
            end
        end
        l_5_0.Parent.MouseButton1Click:Connect(function()
            for l_6_3, l_6_4 in ipairs(workspace.Entities:GetChildren()) do
                if l_6_4:FindFirstChild("HumanoidRootPart") then
                    centesp(l_6_4)
                    createBeam(game.Players.LocalPlayer.Character.HumanoidRootPart, l_6_4.HumanoidRootPart)
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_38_0 = Instance.new("LocalScript", l_0_79)
        l_38_0.Parent.MouseButton1Click:Connect(function()
            while 1 do
                for l_39_3, l_39_4 in ipairs(workspace:GetDescendants()) do
                    local l_39_5 = string.sub(l_39_4.Name, 1, 8)
                    if l_39_5 == "jumpscare" then
                        l_39_4:Destroy()
                    end
                    if l_39_4.Name == "jumpscare" then
                        l_39_4:Destroy()
                    end
                    if l_39_4.Name == "Kills" then
                        l_39_4:Destroy()
                    end
                    if l_39_4:IsA("Sound") and l_39_4:IsDescendantOF(workspace.Entities) then
                        l_39_4:Destroy()
                    end
                end
                wait(5)
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_12_0 = Instance.new("LocalScript", l_0_81)
        l_12_0.Parent.MouseButton1Click:Connect(function()
            workspace.Entities.Howler:ClearAllChildren()
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_15_0 = Instance.new("LocalScript", l_0_82)
        l_15_0.Parent.MouseButton1Click:Connect(function()
            workspace.Entities.Cameraman:ClearAllChildren()
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_31_0 = Instance.new("LocalScript", l_0_83)
        l_31_0.Parent.MouseButton1Click:Connect(function()
            workspace.Entities.Hounds:ClearAllChildren()
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_29_0 = Instance.new("LocalScript", l_0_84)
        l_29_0.Parent.MouseButton1Click:Connect(function()
            workspace.Entities.Starfish:ClearAllChildren()
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_22_0 = Instance.new("LocalScript", l_0_85)
        l_22_0.Parent.MouseButton1Click:Connect(function()
            _G.killall = true
            while 1 do
                if _G.killall == true then
                    wait(5)
                    workspace.Entities:ClearAllChildren()
                    for l_23_3, l_23_4 in ipairs(workspace:GetDescendants()) do
                        if l_23_4.Name == "JumpscareClient" then
                            l_23_4:Destroy()
                        end
                    end
                end
            end
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_33_0 = Instance.new("LocalScript", l_0_86)
        l_33_0.Parent.MouseButton1Click:Connect(function()
            _G.killall = false
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_24_0 = Instance.new("LocalScript", l_0_10)
        for l_24_4, l_24_5 in ipairs(l_24_0.Parent:GetChildren()) do
            if l_24_5.ClassName == "Frame" then
                l_24_5.Active = true
                l_24_5.Selectable = true
                l_24_5.Draggable = true
            end
        end
    end))()
    ;(coroutine.wrap(function()
        local l_36_0 = Instance.new("LocalScript", l_0_5)
        randomString = function()
            local l_37_0, l_37_6 = math.random(10, 20)
            local l_37_1, l_37_7 = nil
            l_37_1 = 1
            l_37_7 = l_37_0
            for l_37_5 = l_37_1, l_37_7 do
                local l_37_4, l_37_5, l_37_10, l_37_11 = nil
                l_37_4 = string
                l_37_4 = l_37_4.char
                l_37_5 = math
                l_37_5 = l_37_5.random
                l_37_10 = 32
                l_37_11 = 126
                do
                    local l_37_13, l_37_14, l_37_15 = nil
                    l_37_4 = l_37_4(l_37_5(l_37_10, l_37_11))
                    local l_37_12 = nil
                end
            end
            local l_37_8 = nil
            do
                local l_37_9 = nil
            end
        end
        l_36_0.Parent.Name = randomString()
        g = l_36_0.Parent
        g.Parent = game.CoreGui
    end))()
    ;(coroutine.wrap(function()
        local l_26_0 = Instance.new("LocalScript", l_0_93)
        l_26_0.Parent.MouseButton1Click:Connect(function()
            l_26_0.Parent.Parent:Destroy()
        end)
    end))()
    ;(coroutine.wrap(function()
        local l_23_0 = Instance.new("LocalScript", l_0_88)
        if syn then
            l_23_0.Parent.Visible = false
            wait(5)
            l_23_0.Parent:Destroy()
        end
    end))()
    ;(coroutine.wrap(function()
        local l_44_0 = Instance.new("LocalScript", l_0_100)
        l_44_0.Parent.MouseButton1Click:Connect(function()
            l_44_0.Parent.Parent:Destroy()
        end)
    end))()
    do
        (coroutine.wrap(function()
            local l_43_0 = Instance.new("LocalScript", l_0_95)
            if syn then
                l_43_0.Parent.Visible = true
                wait(5)
                l_43_0.Parent:Destroy()
            end
        end))()
    end
end
