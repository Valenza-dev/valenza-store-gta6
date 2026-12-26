-- Valenza Store: as regras da loja oficial. Fecha com tiro, briga ou assalto por perto; com a polícia vendo o jogador
-- também fecha; procurado mas fora de vista, só dá para pegar uma roupa provisória, de graça, como no jogo.
local L = { fechada = nil, fuga = false } -- fechada: nil, "confusao" ou "policia"
-- as quatro Endzone no cadastro de lugares do jogo, na ordem de ARARAS.loja
local LOCAL = { 0x02D33CB6, 0x03506874, 0xF3608310, 0xD6E5C34F }
local CONFUSAO, POLICIA = 256, 128 -- "Locked due to disturbance" e "Unavailable while wanted"
local CALMA = 45 -- segundos sem confusão para reabrir
local RAIO = 25

local function call(nome, sig, ...)
	local r = table.pack(pcall(vise.native.call, nome, sig, ...))
	return table.unpack(r, 1, r.n)
end
local function sim(nome, sig, ...) local ok, v = call(nome, sig, ...) return ok and v == true end
local function numero(nome, sig, ...) local ok, v = call(nome, sig, ...) return ok and type(v) == "number" and v or 0 end

local ate, em, antes, foge = 0, 0, nil, false
local function alguemFoge(ponto)
	local sai = buffer.create(16)
	return sim("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", ponto.x, ponto.y, ponto.z + 1, 12, true, true, sai, false, false, false, false)
		and sim("PED::IS_PED_FLEEING", "h->b", buffer.readstring(sai, 0, 16))
end
function L.passa(ped, ponto, d, dz, t)
	local dentro = d < RAIO and dz < 6
	-- o tiro dura um quadro só: olha sempre. O resto, quatro vezes por segundo
	if dentro and sim("PED::IS_PED_SHOOTING", "h->b", ped) then ate = t + CALMA end
	if t < em then
		if t < ate and L.fechada == nil then L.fechada = "confusao" end
		return
	end
	em = t + 0.25
	local estrelas = numero("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
	local visto = false
	if estrelas > 0 then
		local e = numero("LAW::_GET_EVASION_STATE_FOR_PED", "h,i32,b->i32", ped, 0, false)
		visto = e == 1 or e == 5
	end
	local marcas = numero("MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->i32", LOCAL[ponto.loja])
	local trancada = math.floor(marcas / CONFUSAO) % 2 == 1
	if math.floor(marcas / POLICIA) % 2 == 1 then visto = true end
	if dentro and sim("PED::IS_PED_IN_MELEE_COMBAT", "h->b", ped) then ate = t + CALMA end
	if dentro and estrelas == 0 then -- fugindo da polícia, gente correndo é normal e não fecha
		local agora = alguemFoge(ponto)
		if agora and foge then ate = t + CALMA end -- duas leituras seguidas
		foge = agora
	else foge = false end
	L.fuga = estrelas > 0
	L.fechada = (trancada or t < ate) and "confusao" or visto and "policia" or nil
	local s = string.format("%s, procurado %d", L.fechada or "aberta", estrelas)
	if s ~= antes then antes = s vise.log("[valenza] loja " .. ponto.loja .. ": " .. s .. ", marcas " .. marcas) end
end

-- ---- as teclas, como nas araras do jogo ----------------------------------------------------------------------
-- O jogo guarda as teclas em conjuntos. A arara oficial (programa 23eb42804f0887fa) pede o conjunto do menu enquanto está aberta:
-- soco, arma, mira e o resto da rua ficam desligados na origem. Ao sair, troca pelo conjunto de saída por 5 segundos.
-- Os pedidos valem até serem retirados. PLAYER::SET_PLAYER_CONTROL NÃO serve: é tipo 0 congela, 2 tira a colisão e 3 deixa invisível.
local MENU, SAIDA, RESTO = 0x7685CCAB, 0xC13C308E, 5
local menu, saida, saidaAte, confereEm = nil, nil, 0, 0
local function pede(conjunto)
	local ok, id = call("PAD::_ADD_CONTROL_REQUEST", "u32,i32,i32->i32", conjunto, 2, 0)
	if ok and type(id) == "number" and id > 0 then return id end
	return nil, tostring(id)
end
local function retira(id) call("PAD::_DEACTIVATE_CONTROL_REQUEST", "i32->b", id) end
function L.larga() -- tudo de volta agora: mod recarregado ou erro
	if menu then retira(menu) menu = nil end
	if saida then retira(saida) saida = nil end
end
function L.prende(t) -- todo quadro, com a tela aberta
	if saida then retira(saida) saida = nil end
	if t < confereEm then return end
	confereEm = t + 0.5
	if menu and not sim("PAD::_DOES_CONTROL_REQUEST_EXIST", "i32->b", menu) then menu = nil end -- o jogo joga fora ao carregar um save
	if menu then return end
	local id, e = pede(MENU)
	menu = id
	vise.log("[valenza] teclas da loja oficial: " .. (id and "ligadas" or "recusadas, " .. e))
end
function L.solta(t) -- todo quadro, com a tela fechada
	confereEm = 0
	if menu then
		retira(menu)
		menu = nil
		saida, saidaAte = pede(SAIDA), t + RESTO
		vise.log("[valenza] teclas da rua de volta; saída: " .. (saida and "ok" or "recusada"))
	elseif saida and t >= saidaAte then retira(saida) saida = nil end
end
return L
