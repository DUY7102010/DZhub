-- Elemental Power Tycoon | AUTO FARM v3 (Delta / Roblox Luau)
-- Nhận nút bằng SỐ GIÁ trên đầu nút + theo dõi tiền người chơi: đủ tiền mới đạp, nút đã mua/nút ma (không có giá) tự bị loại.
-- Tự động hoàn toàn: nạp là chạy; mua nút theo thứ tự ưu tiên; chờ tiền thì đứng Collect;
-- tự hồi phục khi lỗi / chết / đổi nhà; chống AFK; tự vào lại và tự nạp lại script khi bị văng.

local Players          = game:GetService("Players")
local Workspace        = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local GuiService       = game:GetService("GuiService")
local TeleportService  = game:GetService("TeleportService")
local CoreGui          = game:GetService("CoreGui")
local localPlayer      = Players.LocalPlayer

local genv = (getgenv and getgenv()) or _G
if genv.ETAF_CLEANUP then pcall(genv.ETAF_CLEANUP) end -- chạy lại script = dọn bản cũ rồi nạp mới

-- ===== CẤU HÌNH =====
local CONFIG = {
	AutoStart = true,            -- true: nạp xong là tự farm, không cần bấm nút
	StrictPriority = true,       -- true: nút ưu tiên cao chưa đủ tiền thì chờ (không mua nút thấp hơn); false: mua nút đủ tiền đầu tiên trong danh sách
	LoopDelay = 0.16,            -- nhịp mỗi vòng farm (giây)
	ScanInterval = 3,            -- quét lại danh sách nút mỗi N giây (nặng nên không quét mỗi vòng)
	CollectOscillateAmp = 0.42,  -- biên độ nhún khi đứng Collect
	CollectOscillateSpeed = 18,
	StepAboveOffset = 2.8,       -- đứng cao hơn nút bao nhiêu studs khi đạp
	WaitLimit = 300,             -- chờ 1 nút quá N giây vẫn chưa đủ tiền -> bỏ qua tạm (phòng nút mua bằng Robux...)
	WaitSkip = 120,              -- thời gian bỏ qua (giây)
	StepGiveUp = 8,              -- đạp mãi N giây mà nút xanh không biến mất -> bỏ qua tạm
	StepSkip = 30,
	AntiAfk = true,
	AutoRejoin = true,
	RejoinDelay = 8,             -- giây giữa các lần thử vào lại
	SCRIPT_URL = "",             -- link raw của script này; điền để tự nạp lại sau khi vào lại (cần queue_on_teleport)
	Debug = false,               -- true: in ra console danh sách nút quét được
}

-- Danh sách ưu tiên tuyệt đối từ trên xuống dưới (không phân biệt hoa/thường, không phân biệt dấu)
local PRIORITY_LIST = {
	-- Giai đoạn 1: Máy farm & cơ bản tầng 1
	{ Label = "Dropper 2", Keywords = { "dropper2", "dropper 2" } },
	{ Label = "Dropper 3", Keywords = { "dropper3", "dropper 3" } },
	{ Label = "Dropper 4", Keywords = { "dropper4", "dropper 4" } },
	{ Label = "Dropper 5", Keywords = { "dropper5", "dropper 5" } },
	{ Label = "Walls 1", Keywords = { "wallswalls", "walls" } },
	{ Label = "Door Lasers", Keywords = { "lasersdoor", "door lasers", "lasers" } },
	{ Label = "Walls 2", Keywords = { "walls 2", "walls2" } },
	{ Label = "Walls 3", Keywords = { "walls 3", "walls3" } },

	-- Giai đoạn 2: Tầng 2
	{ Label = "Stairs (Tầng 2)", Keywords = { "stairsstairs", "stairs" } },
	{ Label = "Big Track", Keywords = { "track2", "big track", "bigtrack" } },
	{ Label = "Big Dropper 1", Keywords = { "bigdropper1", "big dropper 1" } },
	{ Label = "Big Dropper 2", Keywords = { "bigdropper2", "big dropper 2" } },
	{ Label = "Big Dropper 3", Keywords = { "bigdropper3", "big dropper 3" } },
	{ Label = "Walls 4", Keywords = { "walls 4", "walls4" } },
	{ Label = "Walls 5", Keywords = { "walls 5", "walls5" } },
	{ Label = "Walls 6", Keywords = { "walls 6", "walls6" } },

	-- Giai đoạn 3: Tầng 3 & Roof
	{ Label = "Third Floor", Keywords = { "thirfloor", "thirdfloor", "third floor", "tang 3" } },
	{ Label = "Stairs 2 (Tầng 3)", Keywords = { "stairs2", "stairs 2" } },
	{ Label = "Super Track", Keywords = { "track3", "super track", "supertrack" } },
	{ Label = "Super Dropper", Keywords = { "superdropper", "super dropper" } },
	{ Label = "Walls 7", Keywords = { "walls 7", "walls7" } },
	{ Label = "Walls 8", Keywords = { "walls 8", "walls8" } },
	{ Label = "Walls 9", Keywords = { "walls 9", "walls9" } },
	{ Label = "Roof", Keywords = { "roof" } },
	{ Label = "Stairs 3", Keywords = { "stairs3", "stairs 3" } },
	{ Label = "Energy Turret", Keywords = { "turret", "energy turret" } },
	{ Label = "Mystery Block", Keywords = { "mysteryblock", "mystery block" } },

	-- Giai đoạn 4: Kỹ năng & trang bị đặc biệt (Tầng 1 -> Tầng 2 -> Tầng 3)
	{ Label = "Miếng đệm khả năng (T1)", Keywords = { "mieng dem kha nang", "ability pad", "power pad" } },
	{ Label = "Miếng đệm khả năng lớn (T2)", Keywords = { "mieng dem kha nang lon", "big ability", "large ability" } },
	{ Label = "Miếng đệm chữa bệnh", Keywords = { "mieng dem chua benh", "heal", "healing" } },
	{ Label = "Cơ thể nguyên tố", Keywords = { "co the nguyen to", "elemental body", "body" } },
	{ Label = "Thú cưng nguyên tố", Keywords = { "thu cung nguyen to", "elemental pet", "pet" } },
	{ Label = "Súng an ninh (T3)", Keywords = { "sung an ninh", "security", "sentry", "gun" } },
	{ Label = "Không kích", Keywords = { "khong kich", "airstrike", "air strike" } },
	{ Label = "Bệ đựng thuốc", Keywords = { "be dung thuoc", "potion", "stand" } },
	{ Label = "Tăng 1 2 3", Keywords = { "tang 1 2 3", "upgrade", "boost" } },
	{ Label = "Tái sinh / Chấp nhận", Keywords = { "tai sinh", "chap nhan", "rebirth", "accept" } },
}

-- ===== TRẠNG THÁI CHUNG =====
local destroyed = false
local run = { on = false, token = 0 }
local conns = {}
local function track(c) conns[#conns + 1] = c return c end

local skippedUntil = setmetatable({}, { __mode = "k" }) -- [part] = thời điểm hết bỏ qua
local cache = { list = {}, dirty = true, scannedAt = 0, tycoonRetryAt = 0, tycoonFails = 0, lastCount = -1 }
local waitState, stepStreak = {}, {}
local lastStepPart = nil
local bought = 0

-- ===== CHUẨN HOÁ CHỮ (bỏ dấu tiếng Việt, hoa -> thường), có bộ nhớ đệm =====
local ACCENT = {}
do
	local groups = {
		a = "àáạảãâầấậẩẫăằắặẳẵ",
		e = "èéẹẻẽêềếệểễ",
		i = "ìíịỉĩ",
		o = "òóọỏõôồốộổỗơờớợởỡ",
		u = "ùúụủũưừứựửữ",
		y = "ỳýỵỷỹ",
		d = "đ",
	}
	for plain, chars in pairs(groups) do
		for _, cp in utf8.codes(chars) do
			ACCENT[utf8.char(cp)] = plain
			-- chữ hoa: Latin-1 (U+00E0..U+00FE) cách 32, còn lại cách 1
			local up = (cp >= 0xE0 and cp <= 0xFE) and (cp - 32) or (cp - 1)
			ACCENT[utf8.char(up)] = plain
		end
	end
end

local normCache, normCount = {}, 0
local function normalizeStr(str)
	if type(str) ~= "string" or str == "" then
		return ""
	end
	local hit = normCache[str]
	if hit then
		return hit
	end
	local s = string.gsub(str, utf8.charpattern, function(ch)
		return ACCENT[ch]
	end)
	s = string.lower(s)
	if normCount > 3000 then
		normCache, normCount = {}, 0
	end
	normCache[str] = s
	normCount += 1
	return s
end

-- Chuẩn hoá sẵn từ khoá một lần duy nhất
for _, rule in ipairs(PRIORITY_LIST) do
	rule.nk = {}
	for _, kw in ipairs(rule.Keywords) do
		local n = normalizeStr(kw)
		if n ~= "" then
			rule.nk[#rule.nk + 1] = n
		end
	end
end

local function getCharacterParts()
	local char = localPlayer.Character
	if not char or not char.Parent then
		return nil, nil
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return nil, nil
	end
	return root, hum
end

-- ===== TÌM NHÀ (TYCOON) CỦA MÌNH =====
local myName = string.lower(localPlayer.Name)
local myDisplay = string.lower(localPlayer.DisplayName)

local function matchesMe(inst)
	local n = string.lower(inst.Name)
	if n == myName or n == myDisplay then
		return true
	end
	local ov = inst:FindFirstChild("Owner")
	if ov then
		if ov:IsA("ObjectValue") and ov.Value == localPlayer then
			return true
		end
		if ov:IsA("StringValue") and string.lower(ov.Value) == myName then
			return true
		end
	end
	return false
end

local function findMyTycoon()
	local char = localPlayer.Character
	-- Lưu ý: Character cũng mang tên người chơi, phải loại ra kẻo nhận nhầm là nhà
	local function ok(inst)
		return (inst:IsA("Model") or inst:IsA("Folder"))
			and inst ~= char
			and not inst:FindFirstChildOfClass("Humanoid")
			and matchesMe(inst)
	end
	-- Quét rẻ trước (cấp 1, cấp 2), cuối cùng mới quét toàn bộ
	local top = Workspace:GetChildren()
	for _, a in ipairs(top) do
		if ok(a) then
			return a
		end
	end
	for _, a in ipairs(top) do
		for _, b in ipairs(a:GetChildren()) do
			if ok(b) then
				return b
			end
		end
	end
	local n = 0
	for _, d in ipairs(Workspace:GetDescendants()) do
		n += 1
		if n % 3000 == 0 then
			task.wait()
		end
		if ok(d) then
			return d
		end
	end
	return nil
end

-- ===== ĐỌC TIỀN CỦA NGƯỜI CHƠI + GIÁ TRÊN ĐẦU NÚT =====
local SUFFIX = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18, sx = 1e21, sp = 1e24, oc = 1e27, no = 1e30, dc = 1e33 }

local function toNumber(num, suf)
	local s
	local mult = SUFFIX[suf]
	if mult then
		if string.find(num, ",", 1, true) and not string.find(num, ".", 1, true) then
			s = string.gsub(num, ",", ".") -- "1,5k" kiểu dấu phẩy thập phân
		else
			s = string.gsub(num, ",", "")
		end
		local n = tonumber(s)
		return n and n * mult or nil
	end
	s = string.gsub(num, ",", "")
	if string.find(s, ".", 1, true) then
		local stripped = string.gsub(s, "%.%d%d%d", "")
		if string.find(stripped, "^%d+$") then
			s = string.gsub(s, "%.", "") -- "8.000" / "1.000.000" kiểu dấu chấm ngăn nghìn
		end
	end
	return tonumber(s)
end

-- "$8,000" | "1,000$" | "$27.1k" | "27.1k" | "$5M"  ->  số
local function parseMoney(text)
	if type(text) ~= "string" or text == "" then
		return nil
	end
	local s = string.lower(text)
	local num, suf = string.match(s, "%$%s*(%d[%d,%.]*)(%a*)")
	if not num then
		num, suf = string.match(s, "(%d[%d,%.]*)(%a*)%s*%$")
	end
	if not num then
		num, suf = string.match(s, "^%s*(%d[%d,%.]*)(%a*)%s*$")
	end
	if not num then
		return nil
	end
	return toNumber(num, suf)
end

-- Giá của nút: bỏ qua nhãn thu nhập ("+15$", "10$/s")
local function parsePrice(text)
	if type(text) ~= "string" or text == "" then
		return nil
	end
	local lower = string.lower(text)
	if string.find(lower, "^%s*%+") or string.find(lower, "/s", 1, true) then
		return nil
	end
	local n = normalizeStr(text)
	if string.find(n, "%f[%a]free%f[%A]") or string.find(n, "mien phi", 1, true) then
		return 0
	end
	return parseMoney(text)
end

local UNITS = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
local function fmt(n)
	for _, u in ipairs(UNITS) do
		if n >= u[1] then
			return string.format("%.2f%s", n / u[1], u[2])
		end
	end
	return tostring(math.floor(n))
end

-- Tìm nguồn "tiền": leaderstats / giá trị dưới Player / attribute / (dự phòng) nhãn chữ trên màn hình
local CASH_KEYS = { "cash", "money", "coins", "coin", "gold", "dollar", "tien" }
local CASH_BAD = { "total", "persec", "per sec", "rate", "income", "earn", "max", "best", "lifetime", "spent", "gain", "multi" }
local function cashRank(name)
	local n = normalizeStr(name)
	for _, bad in ipairs(CASH_BAD) do
		if string.find(n, bad, 1, true) then
			return nil
		end
	end
	for i, k in ipairs(CASH_KEYS) do
		if n == k then
			return i
		end
	end
	for i, k in ipairs(CASH_KEYS) do
		if string.find(n, k, 1, true) then
			return 100 + i
		end
	end
	return nil
end

local cashState = { src = nil, nextProbe = 0, announced = nil }

local function findCashSource()
	local best, bestScore = nil, math.huge
	local function consider(src, score)
		if score < bestScore then
			best, bestScore = src, score
		end
	end
	local function scanValue(v, bonus)
		local rank = cashRank(v.Name)
		if not rank then
			return
		end
		if v:IsA("IntValue") or v:IsA("NumberValue") then
			consider({ kind = "num", inst = v, desc = v:GetFullName() }, rank - bonus)
		elseif v:IsA("StringValue") and parseMoney(v.Value) then
			consider({ kind = "str", inst = v, desc = v:GetFullName(), approx = true }, rank - bonus + 5)
		end
	end

	for _, child in ipairs(localPlayer:GetChildren()) do
		local cn = child.Name
		if cn ~= "PlayerGui" and cn ~= "PlayerScripts" and cn ~= "Backpack" and cn ~= "StarterGear" then
			local bonus = (cn == "leaderstats") and 50 or 0
			scanValue(child, bonus)
			if child:IsA("Folder") or child:IsA("Configuration") then
				for _, d in ipairs(child:GetDescendants()) do
					scanValue(d, bonus)
				end
			end
		end
	end
	for name, val in pairs(localPlayer:GetAttributes()) do
		if type(val) == "number" then
			local rank = cashRank(name)
			if rank then
				consider({ kind = "attr", name = name, desc = "Attribute " .. name }, rank + 2)
			end
		end
	end

	if not best then -- dự phòng: nhãn chữ hiển thị tiền trong PlayerGui (chỉ chính xác tương đối, vd "27.1k")
		local pg = localPlayer:FindFirstChild("PlayerGui")
		if pg then
			local n = 0
			for _, d in ipairs(pg:GetDescendants()) do
				n += 1
				if n % 3000 == 0 then
					task.wait()
				end
				if d:IsA("TextLabel") and d.Visible and d.Text ~= "" then
					local rank = cashRank(d.Name) or (d.Parent and cashRank(d.Parent.Name))
					if rank and parseMoney(d.Text) then
						consider({ kind = "gui", inst = d, desc = d:GetFullName(), approx = true }, rank + 200)
					end
				end
			end
		end
	end
	return best
end

local function readSource(src)
	if src.kind == "attr" then
		local v = localPlayer:GetAttribute(src.name)
		return type(v) == "number" and v or nil
	end
	local inst = src.inst
	if not inst or not inst.Parent then
		return nil
	end
	if src.kind == "num" then
		return inst.Value
	elseif src.kind == "str" then
		return parseMoney(inst.Value)
	elseif src.kind == "gui" then
		return parseMoney(inst.Text)
	end
	return nil
end

local function readCash()
	local src = cashState.src
	if src then
		local v = readSource(src)
		if v then
			return v, src
		end
		cashState.src = nil -- mất nguồn -> dò lại
	end
	local now = os.clock()
	if now >= cashState.nextProbe then
		cashState.nextProbe = now + 5
		src = findCashSource()
		cashState.src = src
		if src then
			if cashState.announced ~= src.desc then
				cashState.announced = src.desc
				print("[Farm] Nguồn tiền: " .. src.desc)
			end
			local v = readSource(src)
			if v then
				return v, src
			end
		end
	end
	return nil, nil
end

-- ===== QUÉT NÚT THEO "SỐ GIÁ TRÊN ĐẦU NÚT" (chạy mỗi vài giây, KHÔNG chạy mỗi vòng) =====
local function underCollector(inst, root)
	local cur = inst.Parent
	for _ = 1, 3 do
		if not cur or cur == root then
			return false
		end
		local n = string.lower(cur.Name)
		if n == "collector" or n == "collect" then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function hasTouch(p)
	return p:FindFirstChildOfClass("TouchTransmitter") ~= nil
end
local function isButtonName(p)
	return string.find(string.lower(p.Name), "button", 1, true) ~= nil
end

-- Tìm đúng 1 nút trong khối; nếu có nhiều nút (khối chung) thì bỏ, tránh gán nhầm
local function findButtonIn(container)
	local named, touchOnly = {}, {}
	for _, d in ipairs(container:GetDescendants()) do
		if d:IsA("BasePart") then
			if isButtonName(d) then
				named[#named + 1] = d
			elseif hasTouch(d) then
				touchOnly[#touchOnly + 1] = d
			end
		end
	end
	if #named == 1 then
		return named[1]
	end
	if #named == 0 and #touchOnly == 1 then
		return touchOnly[1]
	end
	return nil
end

-- Từ khung giá (Billboard/SurfaceGui) suy ra part để đạp
local function resolveButtonPart(g, root)
	local host = g.Adornee or g.Parent
	if host and host:IsA("Attachment") then
		host = host.Parent
	end
	if not host or host == root then
		return nil
	end
	if host:IsA("BasePart") then
		if isButtonName(host) or hasTouch(host) then
			return host
		end
		local p = host.Parent
		if p and p ~= root then
			return findButtonIn(p)
		end
		return nil
	elseif host:IsA("Model") or host:IsA("Folder") then
		return findButtonIn(host)
	end
	return nil
end

-- Khớp từ khoá có ranh giới: ký tự đứng trước không phải chữ cái, ký tự đứng sau không phải chữ số
local function kwFind(chunk, kw)
	local init = 1
	while true do
		local s, e = string.find(chunk, kw, init, true)
		if not s then
			return false
		end
		local before = s > 1 and string.sub(chunk, s - 1, s - 1) or ""
		local after = string.sub(chunk, e + 1, e + 1)
		if not string.find(before, "^%a") and not string.find(after, "^%d") then
			return true
		end
		init = s + 1
	end
end

-- Chọn luật có từ khoá DÀI nhất khớp được; hoà thì ưu tiên chữ gần nút hơn, rồi luật đứng trước
local function classify(chunks)
	local bestRule, bestScore = nil, -1
	for idx, rule in ipairs(PRIORITY_LIST) do
		for _, kw in ipairs(rule.nk) do
			for ci, chunk in ipairs(chunks) do
				if kwFind(chunk, kw) then
					local score = #kw * 10 - ci
					if score > bestScore then
						bestRule, bestScore = idx, score
					end
					break
				end
			end
		end
	end
	return bestRule
end

local function scanTycoon(tycoon)
	local byPart, seqN = {}, 0
	local collect, collectLoose

	local function considerLabel(label, g)
		if not label.Visible or g.Enabled == false then
			return
		end
		local price = parsePrice(label.Text)
		if not price then
			return
		end
		local part = resolveButtonPart(g, tycoon)
		if not part or byPart[part] then
			return
		end
		if string.lower(part.Name) == "collect" or underCollector(part, tycoon) then
			return
		end
		-- Chữ dùng để xếp thứ tự ưu tiên: tên part, các nhãn khác trong khung giá, tên các khối cha
		local chunks = {}
		local own = normalizeStr(part.Name)
		if own ~= "button" then
			chunks[#chunks + 1] = own
		end
		local texts = {}
		for _, d in ipairs(g:GetDescendants()) do
			if d:IsA("TextLabel") and d ~= label and d.Text ~= "" then
				texts[#texts + 1] = d.Text
			end
		end
		if #texts > 0 then
			chunks[#chunks + 1] = normalizeStr(table.concat(texts, " | "))
		end
		local cur, depth = part.Parent, 0
		while cur and cur ~= tycoon and cur ~= Workspace and depth < 3 do
			chunks[#chunks + 1] = normalizeStr(cur.Name)
			cur = cur.Parent
			depth += 1
		end
		seqN += 1
		byPart[part] = { part = part, txt = label, price = price, chunks = chunks, seq = seqN }
	end

	local n = 0
	for _, d in ipairs(tycoon:GetDescendants()) do
		n += 1
		if n % 4000 == 0 then
			task.wait()
		end
		if d:IsA("BasePart") then
			local ln = string.lower(d.Name)
			if ln == "collect" then
				local pn = d.Parent and string.lower(d.Parent.Name) or ""
				if pn == "collector" then
					collect = collect or d
				else
					collectLoose = collectLoose or d
				end
			elseif string.find(ln, "button", 1, true) and underCollector(d, tycoon) then
				collectLoose = collectLoose or d
			end
		elseif d:IsA("TextLabel") or d:IsA("TextButton") then
			local g = d:FindFirstAncestorWhichIsA("BillboardGui") or d:FindFirstAncestorWhichIsA("SurfaceGui")
			if g then
				considerLabel(d, g)
			end
		end
	end

	-- Dự phòng: khung giá nằm trong PlayerGui nhưng gắn (Adornee) vào part của nhà mình
	if next(byPart) == nil then
		local pg = localPlayer:FindFirstChild("PlayerGui")
		if pg then
			for _, g in ipairs(pg:GetDescendants()) do
				if (g:IsA("BillboardGui") or g:IsA("SurfaceGui")) and g.Adornee and g.Adornee:IsDescendantOf(tycoon) then
					for _, d in ipairs(g:GetDescendants()) do
						if d:IsA("TextLabel") or d:IsA("TextButton") then
							considerLabel(d, g)
						end
					end
				end
			end
		end
	end

	local total = #PRIORITY_LIST
	local list = {}
	for _, c in pairs(byPart) do
		c.order = classify(c.chunks) or (total + 1)
		if c.order <= total then
			c.name = PRIORITY_LIST[c.order].Label
		else
			c.name = c.part.Parent and c.part.Parent.Name or c.part.Name
		end
		list[#list + 1] = c
	end
	table.sort(list, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		if a.price ~= b.price then
			return a.price < b.price -- nút chưa có trong danh sách: mua nút rẻ trước
		end
		return a.seq < b.seq
	end)

	cache.list = list
	cache.collect = collect or collectLoose
	cache.dirty = false
	cache.scannedAt = os.clock()

	if #list ~= cache.lastCount then
		cache.lastCount = #list
		if #list == 0 then
			warn("[Farm] Không thấy nút nào có số giá trên đầu trong " .. tycoon:GetFullName())
		end
	end
	if CONFIG.Debug then
		print(("[Farm] Quét: %d nút có giá, collect = %s"):format(#list, cache.collect and cache.collect:GetFullName() or "không có"))
		for _, c in ipairs(list) do
			print(("  #%d  %s  %s  ->  %s"):format(c.order, c.name, fmt(c.price), c.part:GetFullName()))
		end
	end
end

-- ===== KIỂM TRA NÚT (nhẹ, chạy mỗi vòng) =====
local function isLive(part)
	return part:IsDescendantOf(Workspace) and part.Transparency < 0.95 and part.CanTouch ~= false
end

-- Chỉ dùng khi KHÔNG đọc được tiền: nút xanh = đủ tiền
local function isButtonGreen(part)
	local c = part.Color
	return c.G > 0.45 and c.G > (c.R + 0.15) and c.G > (c.B + 0.10)
end

-- ===== HÀNH ĐỘNG =====
local hasFTI = typeof(firetouchinterest) == "function"
local function touch(root, part, hold)
	if not hasFTI then
		return
	end
	pcall(function()
		firetouchinterest(root, part, 0)
		task.wait(hold)
		firetouchinterest(root, part, 1)
	end)
end

local oscPhase = 0
local function doCollect(collectPart)
	local root = getCharacterParts()
	if not root then
		return
	end
	oscPhase += CONFIG.CollectOscillateSpeed * CONFIG.LoopDelay
	local y = collectPart.Size.Y * 0.5 + 2.6 + math.sin(oscPhase) * CONFIG.CollectOscillateAmp
	pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = CFrame.new(collectPart.Position + Vector3.new(0, y, 0))
	end)
	touch(root, collectPart, 0.025)
end

local function doStep(btnPart)
	local root, hum = getCharacterParts()
	if not root then
		return
	end
	pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = CFrame.new(btnPart.Position + Vector3.new(0, btnPart.Size.Y * 0.5 + CONFIG.StepAboveOffset, 0))
	end)
	touch(root, btnPart, 0.035)
	if hum then
		pcall(function()
			hum:Move(Vector3.new(0, 0, -1), true)
		end)
	end
end

-- ===== UI (khai báo trước, dựng ở cuối) =====
local ui = {}
local lastStatus = ""

local function setStatus(msg)
	local full = msg .. "  |  Đã mua: " .. bought
	if full == lastStatus then
		return
	end
	lastStatus = full
	if ui.status then
		ui.status.Text = full
	end
end

local function refreshToggle()
	if not ui.toggle then
		return
	end
	if run.on then
		ui.toggle.Text = "Auto Farm: ĐANG BẬT (chạm để tắt)"
		ui.toggle.BackgroundColor3 = Color3.fromRGB(195, 120, 35)
	else
		ui.toggle.Text = "Auto Farm: TẮT (chạm để bật)"
		ui.toggle.BackgroundColor3 = Color3.fromRGB(45, 135, 85)
	end
end

local function skipPart(cand, seconds, why)
	skippedUntil[cand.part] = os.clock() + seconds
	warn(("[Farm] Bỏ qua tạm %ds - %s: %s (%s)"):format(seconds, why, cand.name, cand.part:GetFullName()))
	setStatus("Bỏ qua tạm: " .. cand.name)
end

-- ===== MỘT VÒNG FARM (trả về số giây nghỉ) =====
local function farmTick()
	local now = os.clock()
	local root, hum = getCharacterParts()
	if not root or hum.Health <= 0 then
		setStatus("Chờ nhân vật...")
		return 0.5
	end

	-- 1) Nhà của mình (có cache, chỉ tìm lại khi mất)
	local tycoon = cache.tycoon
	if not tycoon or not tycoon:IsDescendantOf(Workspace) then
		cache.tycoon = nil
		if now < cache.tycoonRetryAt then
			return 0.5
		end
		tycoon = findMyTycoon()
		if not tycoon then
			cache.tycoonFails += 1
			cache.tycoonRetryAt = os.clock() + math.min(1 + cache.tycoonFails, 5)
			setStatus("Chưa thấy nhà mang tên: " .. localPlayer.Name)
			return 0.6
		end
		cache.tycoon, cache.dirty, cache.tycoonFails = tycoon, true, 0
	end

	-- 2) Quét lại danh sách nút khi cần (cưỡng bức quét tối đa 2 lần/giây)
	local since = now - cache.scannedAt
	if (cache.dirty and since > 0.5) or since > CONFIG.ScanInterval then
		scanTycoon(tycoon)
		now = os.clock()
	end

	-- 3) Đếm số nút đã mua (nút vừa đạp đã biến mất)
	if lastStepPart and not isLive(lastStepPart) then
		bought += 1
		lastStepPart = nil
		cache.dirty = true
	end

	-- 4) Tiền hiện có
	local cash, src = readCash()
	local approx = src and src.approx

	-- 5) Chọn nút theo thứ tự ưu tiên, đọc giá trực tiếp từ số trên đầu nút
	local target, targetPrice, targetAfford
	for _, c in ipairs(cache.list) do
		if not c.part:IsDescendantOf(Workspace) or not c.txt.Parent then
			cache.dirty = true
		elseif isLive(c.part) then
			local exp = skippedUntil[c.part]
			if not exp or now >= exp then
				local price = parsePrice(c.txt.Text)
				if not price then
					cache.dirty = true -- số giá biến mất (đã mua / đổi chữ)
				else
					local aff
					if cash then
						aff = cash >= price * (approx and 0.996 or 1)
					else
						aff = isButtonGreen(c.part)
					end
					if CONFIG.StrictPriority then
						target, targetPrice, targetAfford = c, price, aff
						break
					elseif aff then
						target, targetPrice, targetAfford = c, price, true
						break
					elseif not target then
						target, targetPrice, targetAfford = c, price, false
					end
				end
			end
		end
	end

	local collectPart = cache.collect
	if collectPart and not collectPart:IsDescendantOf(Workspace) then
		collectPart, cache.collect, cache.dirty = nil, nil, true
	end
	local function collectOrIdle()
		if collectPart then
			doCollect(collectPart)
		end
	end

	-- 6) Hành động
	local cashText = cash and ("có " .. fmt(cash)) or "không đọc được tiền, dùng màu nút"
	if not target then
		waitState, stepStreak = {}, {}
		setStatus("Không còn nút mở -> Collect...  (" .. cashText .. ")")
		collectOrIdle()
	elseif targetAfford then
		waitState = {}
		if stepStreak.part ~= target.part then
			stepStreak = { part = target.part, since = now }
		end
		if (now - stepStreak.since) > CONFIG.StepGiveUp then
			skipPart(target, CONFIG.StepSkip, "đạp mãi không mua được")
			stepStreak = {}
		else
			setStatus("Đủ tiền -> Đạp: " .. target.name .. " (" .. fmt(targetPrice) .. ")")
			lastStepPart = target.part
			doStep(target.part)
		end
	else
		stepStreak = {}
		if waitState.part ~= target.part then
			waitState = { part = target.part, since = now }
		end
		if (now - waitState.since) > CONFIG.WaitLimit then
			skipPart(target, CONFIG.WaitSkip, "chờ quá lâu chưa đủ tiền")
			waitState = {}
		else
			setStatus("Chờ tiền: " .. target.name .. " " .. fmt(targetPrice) .. " (" .. cashText .. ") -> Collect")
			collectOrIdle()
		end
	end

	return CONFIG.LoopDelay
end

-- ===== BẬT / TẮT FARM =====
local function stopFarm()
	run.on = false
	run.token += 1
	lastStepPart = nil
	waitState, stepStreak = {}, {}
	setStatus("Đã dừng")
	refreshToggle()
end

local function startFarm()
	if destroyed or run.on then
		return
	end
	run.on = true
	run.token += 1
	local myToken = run.token
	cache.dirty = true
	setStatus("Đang chạy...")
	refreshToggle()

	task.spawn(function()
		while run.on and run.token == myToken and not destroyed do
			local ok, res = pcall(farmTick)
			local delay = CONFIG.LoopDelay
			if ok then
				if type(res) == "number" then
					delay = res
				end
			else
				-- Lỗi ở 1 vòng không làm chết cả script: ghi log, quét lại rồi chạy tiếp
				warn("[Farm] Lỗi vòng lặp: " .. tostring(res))
				setStatus("Lỗi, tự thử lại...")
				cache.dirty = true
				delay = 1
			end
			task.wait(delay)
		end
		if run.token == myToken then
			run.on = false
			refreshToggle()
		end
	end)
end

-- ===== UI =====
local function getUiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then
		return h
	end
	if pcall(function() return CoreGui:GetChildren() end) then
		return CoreGui
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(handle, target, gui)
	local dragging, startInput, startPos, startUi = false, nil, nil, nil
	handle.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
			return
		end
		dragging, startInput = true, input
		startPos, startUi = input.Position, target.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input ~= startInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local d = input.Position - startPos
		target.Position = UDim2.new(startUi.X.Scale, startUi.X.Offset + d.X, startUi.Y.Scale, startUi.Y.Offset + d.Y)
		-- giữ UI luôn nằm trong màn hình
		local vp, ap, sz = gui.AbsoluteSize, target.AbsolutePosition, target.AbsoluteSize
		local dx = math.clamp(ap.X, 0, math.max(vp.X - sz.X, 0)) - ap.X
		local dy = math.clamp(ap.Y, 0, math.max(vp.Y - sz.Y, 0)) - ap.Y
		if dx ~= 0 or dy ~= 0 then
			target.Position += UDim2.fromOffset(dx, dy)
		end
	end))
end

local function createUi()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ElementalTycoonAutoGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = getUiParent()

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 260, 0, 98)
	panel.Position = UDim2.new(0.5, -130, 0.14, 0)
	panel.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -40, 0, 22)
	title.Position = UDim2.new(0, 10, 0, 2)
	title.BackgroundTransparency = 1
	title.Text = "Auto Tycoon (" .. localPlayer.Name .. ")"
	title.TextColor3 = Color3.fromRGB(235, 238, 245)
	title.TextSize = 12
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = panel

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 22, 0, 22)
	closeBtn.Position = UDim2.new(1, -26, 0, 3)
	closeBtn.BackgroundColor3 = Color3.fromRGB(180, 45, 55)
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.TextSize = 12
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.BorderSizePixel = 0
	closeBtn.AutoButtonColor = false
	closeBtn.Parent = panel
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

	local toggle = Instance.new("TextButton")
	toggle.Size = UDim2.new(1, -20, 0, 30)
	toggle.Position = UDim2.new(0, 10, 0, 28)
	toggle.BackgroundColor3 = Color3.fromRGB(45, 135, 85)
	toggle.Text = ""
	toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggle.TextSize = 12
	toggle.Font = Enum.Font.GothamBold
	toggle.BorderSizePixel = 0
	toggle.AutoButtonColor = false
	toggle.Parent = panel
	Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 6)

	local status = Instance.new("TextLabel")
	status.Size = UDim2.new(1, -20, 0, 32)
	status.Position = UDim2.new(0, 10, 0, 62)
	status.BackgroundTransparency = 1
	status.Text = "Sẵn sàng"
	status.TextColor3 = Color3.fromRGB(175, 185, 205)
	status.TextSize = 10
	status.Font = Enum.Font.Gotham
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.TextYAlignment = Enum.TextYAlignment.Top
	status.TextWrapped = true
	status.Parent = panel

	ui.gui, ui.toggle, ui.status = gui, toggle, status
	makeDraggable(panel, panel, gui)

	toggle.Activated:Connect(function()
		if destroyed then
			return
		end
		if run.on then
			stopFarm()
		else
			startFarm()
		end
	end)
	closeBtn.Activated:Connect(function()
		if ui.destroy then
			ui.destroy()
		end
	end)
	refreshToggle()
end

local function destroyScript()
	if destroyed then
		return
	end
	destroyed = true
	stopFarm()
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	if ui.gui then
		ui.gui:Destroy()
	end
	if genv.ETAF_CLEANUP == destroyScript then
		genv.ETAF_CLEANUP = nil
	end
end
ui.destroy = destroyScript
genv.ETAF_CLEANUP = destroyScript

-- ===== CHỐNG AFK =====
if CONFIG.AntiAfk then
	track(localPlayer.Idled:Connect(function()
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
		end)
	end))
end

-- ===== TỰ VÀO LẠI + TỰ NẠP LẠI SCRIPT =====
if CONFIG.SCRIPT_URL ~= "" and typeof(queue_on_teleport) == "function" then
	pcall(queue_on_teleport, ('loadstring(game:HttpGet("%s"))()'):format(CONFIG.SCRIPT_URL))
end

if CONFIG.AutoRejoin then
	local rejoining = false
	local function rejoin()
		if rejoining or destroyed then
			return
		end
		rejoining = true
		task.spawn(function()
			while not destroyed do
				pcall(function()
					if #Players:GetPlayers() <= 1 then
						TeleportService:Teleport(game.PlaceId, localPlayer)
					else
						TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
					end
				end)
				task.wait(CONFIG.RejoinDelay)
			end
			rejoining = false
		end)
	end
	track(GuiService.ErrorMessageChanged:Connect(function(msg)
		if msg and msg ~= "" then
			rejoin()
		end
	end))
	pcall(function()
		local overlay = CoreGui.RobloxPromptGui.promptOverlay
		track(overlay.ChildAdded:Connect(function(c)
			if c.Name == "ErrorPrompt" then
				rejoin()
			end
		end))
	end)
end

-- ===== KHỞI ĐỘNG =====
createUi()
if CONFIG.AutoStart then
	task.defer(startFarm)
end
