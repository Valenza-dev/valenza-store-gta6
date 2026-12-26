-- Visão livre no provador, como na seleção de roupas do jogo: a vida continua, mas nada fica entre a câmera e a roupa.
-- 1. Ao abrir, raios procuram parede e arara e escolhem o ângulo livre mais próximo da câmera do jogo.
-- 2. Quem passa entre a câmera e o personagem deixa de ser desenhado só enquanto atrapalha, e volta logo depois.
local V = {}
local N = vise.native
local function call(nome, sig, ...) return pcall(N.call, nome, sig, ...) end
local function log(s) vise.log("[valenza] " .. s) end
local max, min, abs, sin, cos, pi = math.max, math.min, math.abs, math.sin, math.cos, math.pi
local function num(...)
	for i = 1, select("#", ...) do local v = select(i, ...) if type(v) ~= "number" or v ~= v then return false end end
	return true
end

-- ---- parede, arara e móveis ------------------------------------------------------------------------
local FIXO = 81 -- cenário, objetos e vidro; pessoas ficam de fora, delas cuida a segunda parte
local semRaio = false
local function raio(ped, x, y, z, x2, y2, z2) -- metros livres, ou nil = nada no caminho
	if semRaio then return nil end
	local ok, id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z, x2, y2, z2, FIXO, ped, 4)
	if not ok or type(id) ~= "number" then semRaio = true log("sem sensor de parede: " .. tostring(id)) return nil end
	local bate, p, nor, quem = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
	local okr, r = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", id, bate, p, nor, quem, false)
	if not okr or r ~= 2 or buffer.readu32(bate, 0) == 0 then return nil end
	local dx, dy = buffer.readf32(p, 0) - x, buffer.readf32(p, 4) - y
	return num(dx, dy) and math.sqrt(dx * dx + dy * dy) or nil
end
-- só paredes contam (1 = cenário fixo): arara e manequim no meio não escondem a marca da loja
function V.semParede(ped, x, y, z, x2, y2, z2)
	local certo = FIXO
	FIXO = 1
	local l = raio(ped, x, y, z, x2, y2, z2)
	FIXO = certo
	return l == nil
end
local SAI = 0.3 -- o raio começa na frente do corpo
local PONTOS = { { 0, 0.2 }, { -0.26, 0.5 }, { 0.26, 0.5 }, { -0.26, -0.3 }, { 0.26, -0.3 } }
local function livre(ped, o, ang, d) -- até onde a câmera pode recuar nesse ângulo
	local ux, uy = -sin(ang), cos(ang)
	local menor = d
	for _, q in ipairs(PONTOS) do
		local lx, ly = -uy * q[1], ux * q[1]
		local l = raio(ped, o.x + ux * SAI + lx, o.y + uy * SAI + ly, o.z + q[2], o.x + ux * d + lx * 0.4, o.y + uy * d + ly * 0.4, o.z + 0.45)
		if l then menor = min(menor, l + SAI) end
	end
	return menor
end
local GIROS = { 0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4, 1.9, -1.9, 2.5, -2.5, pi }
local FOLGA = 0.2
function V.angulo(ped, o, ang, dist) -- devolve ângulo e distância com o caminho limpo
	local melhor, nota, dm = ang, -99, dist
	for _, g in ipairs(GIROS) do
		local l = livre(ped, o, ang + g, dist + FOLGA)
		if l >= dist + FOLGA - 0.01 then melhor, dm = ang + g, dist break end
		local n = l - abs(g) * 0.25
		if n > nota then melhor, nota, dm = ang + g, n, l - FOLGA end
	end
	dm = max(1.25, min(dist, dm))
	if melhor ~= ang or dm < dist - 0.05 then log(string.format("câmera desviou: %.0f graus, %.1f m", math.deg(melhor - ang), dm)) end
	return melhor, dm
end

-- ---- pessoas ---------------------------------------------------------------------------------------
local vistos, sumidos = {}, {} -- quem está por perto; quem não está sendo desenhado
local buscaEm, semBusca = 0, false
local function existe(p)
	if p == nil or N.handle_valid(p) ~= true then return false end
	local ok, e = call("ENTITY::DOES_ENTITY_EXIST", "h->b", p)
	return ok and e == true
end
local function mostra(p)
	sumidos[p] = nil
	if existe(p) then call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p, true) end
end
function V.solta() -- devolve todo mundo
	local l = {}
	for p in pairs(sumidos) do l[#l + 1] = p end
	for _, p in ipairs(l) do mostra(p) end
	vistos, buscaEm = {}, 0
end
local function anota(p, eu) if p ~= eu and existe(p) then vistos[p] = 1 end end
local function busca(eu, o, cx, cy)
	local ok, p = call("PLAYER::_GET_PARTNER_PED", "->h")
	if ok then anota(p, eu) end
	if semBusca then return end
	for i = 0, 2 do -- três pontos entre a câmera e o personagem
		local k = i * 0.3
		local sai = buffer.create(16)
		local okp, tem = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", cx + (o.x - cx) * k, cy + (o.y - cy) * k, o.z, 1.2, true, true, sai, false, false, false, false)
		if not okp then semBusca = true log("sem busca de pessoas: " .. tostring(tem)) return end
		if tem == true then anota(buffer.readstring(sai, 0, 16), eu) end
	end
end
function V.atrapalha(px, py, pz, o, cx, cy, folga) -- a pessoa cobre o personagem visto da câmera?
	if abs(pz - o.z) > 2 then return false end
	local dx, dy = o.x - cx, o.y - cy
	local d = max(0.1, math.sqrt(dx * dx + dy * dy))
	dx, dy = dx / d, dy / d
	local t = (px - cx) * dx + (py - cy) * dy
	if t < -0.45 - folga or t > d - 0.12 + folga then return false end
	return abs((px - cx) * dy - (py - cy) * dx) < 0.5 + 0.38 * max(0, t) / d + folga
end
function V.passa(eu, o, cx, cy, dt)
	buscaEm = buscaEm - dt
	if buscaEm <= 0 then
		buscaEm = 0.1
		for p, n in pairs(vistos) do vistos[p] = n < 20 and n + 1 or nil end -- some da lista depois de 2 s longe
		for p in pairs(sumidos) do vistos[p] = 1 end
		busca(eu, o, cx, cy)
	end
	local volta = {}
	for p in pairs(vistos) do
		local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)
		local tapa = ok and num(x, y, z) and existe(p) and V.atrapalha(x, y, z, o, cx, cy, sumidos[p] and 0.15 or 0)
		if tapa and not sumidos[p] then
			sumidos[p] = true
			call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p, false)
			log("alguém na frente da câmera: fora da vista enquanto passa")
		elseif not tapa and sumidos[p] then volta[#volta + 1] = p end
	end
	for _, p in ipairs(volta) do mostra(p) end
end
return V
