SERVICES.RunService.RenderStepped:Connect(function()
	for _, f in ipairs(workspace:GetChildren()) do
		if f.Name == "ClientGunDrop" then
			for _, d in ipairs(f:GetDescendants()) do
				if d.Name == "DropWeld" then d.Part1.CFrame = d.Part0.CFrame * d.C0 end
			end
		end
	end
end)
