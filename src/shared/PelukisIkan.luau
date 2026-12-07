--!strict
-- Melukis bentuk vektor dari GambarIkan sebagai deretan Frame, tanpa aset unggahan.
local Gambar = require(script.Parent:WaitForChild("GambarIkan") :: ModuleScript) :: any

local Pelukis = {}

local WATER = Color3.fromRGB(40, 70, 92)

function Pelukis.paint(parent: Instance, id: string): Frame
	local canvas = Instance.new("Frame")
	canvas.Name = "Ikan_" .. id
	canvas.BackgroundColor3 = WATER
	canvas.BorderSizePixel = 0

	for _, span in Gambar.spans(id) do
		local line = Instance.new("Frame")
		line.Position = UDim2.fromScale(span.x / Gambar.WIDTH, span.y / Gambar.HEIGHT)
		-- lebih satu piksel agar tidak ada celah antarbaris saat diskalakan
		line.Size = UDim2.new(span.w / Gambar.WIDTH, 0, 1 / Gambar.HEIGHT, 1)
		line.BackgroundColor3 = Color3.fromRGB(span.color[1], span.color[2], span.color[3])
		line.BorderSizePixel = 0
		line.Parent = canvas
	end

	canvas.Parent = parent
	return canvas
end

return Pelukis
