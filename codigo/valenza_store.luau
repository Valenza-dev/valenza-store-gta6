-- Valenza Store: loja só com as roupas feitas do zero, nas araras das quatro Endzone de Vice City.
-- As peças são itens de verdade do jogo: a ficha e a estampa vêm nos arquivos do jogo e o VISE coloca no
-- guarda-roupa. Comprou, fica no save e continua vestida até trocar.
-- Criado por Valenza.dev
local T = require("valenza_tela")
local V = require("valenza_vista")
local R = require("valenza_roupa")
local L = require("valenza_regras")
local M = require("valenza_paineis")
local G = require("valenza_presente")
local Loja = require("wardrobe_shop")
local GameUI = require("game_ui")
local Botao = require("prompt_helpers")
local N, COR = vise.native, T.COR
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local NOME = "Valenza Store"
-- As quatro Endzone usam o mesmo interior: as nossas camisas estão em duas pilhas de cada uma. x, y = onde a pessoa para,
-- ax, ay = a pilha, z = o chão, fx, fy = onde aparece o F (na frente da nossa camisa da parede, 13 cm fora do
-- tecido; a camisa ao lado é a original, com o F do futebol americano). Só abre na frente de uma delas.
local ARARAS = {
	{ loja = 1, x = 1736.08, y = 431.60, ax = 1736.02, ay = 431.01, fx = 1735.62, fy = 431.07, z = 2.72 },  -- Ocean Beach
	{ loja = 1, x = 1734.55, y = 436.46, ax = 1734.61, ay = 437.05, fx = 1734.62, fy = 436.98, z = 2.72 },
	{ loja = 2, x = 1576.93, y = 215.36, ax = 1576.35, ay = 215.51, fx = 1576.48, fy = 215.91, z = 13.99 }, -- Ocean Beach, dentro do shopping
	{ loja = 2, x = 1581.97, y = 216.01, ax = 1582.55, ay = 215.85, fx = 1582.48, fy = 215.86, z = 13.99 },
	{ loja = 3, x = 1884.35, y = 1367.87, ax = 1884.40, ay = 1367.27, fx = 1883.99, fy = 1367.27, z = 3.19 }, -- Washington Beach
	{ loja = 3, x = 1882.01, y = 1372.38, ax = 1881.95, ay = 1372.98, fx = 1881.98, fy = 1372.91, z = 3.19 },
	{ loja = 4, x = -171.18, y = -101.90, ax = -171.72, ay = -101.65, fx = -171.53, fy = -101.29, z = 2.34 }, -- Centro
	{ loja = 4, x = -166.10, y = -102.13, ax = -165.56, ay = -102.39, fx = -165.63, fy = -102.37, z = 2.34 },
}
local ALCANCE = 1.3
local PONTO = ARARAS[1] -- a pilha mais próxima do jogador
local PRECO = 150
local JASON, LUCIA = 0x072B3FF4, 0xD058819F
-- modelo = camiseta do jogo que empresta o corte e o registro; slot = encaixe das roupas no guarda-roupa
local CORTES = {
	jason = { quem = "jason", modelo = 0x7D148782, slot = 0xBA83522E },
	lucia = { quem = "lucia", modelo = 0x0868019C, slot = 0x207EC4AF }, -- a do Jason, larga
	justa = { quem = "lucia", modelo = 0x03DAD378, slot = 0x207EC4AF }, -- feminina, marca a cintura
	crop = { quem = "lucia", modelo = 0x00E06EBF, slot = 0x207EC4AF },  -- amarrada, barriga de fora
}
local DONO = {
	[JASON] = { quem = "jason", abas = { "jason" } },
	[LUCIA] = { quem = "lucia", abas = { "crop", "justa", "lucia" }, nomes = { "AMARRADA", "JUSTA", "LARGA" } },
}
local PECAS = {
	{ id = "valenza10", nome = "Valenza 10", texto = "Rosa dos ventos dourada, faixa preta e o 10 nas costas.", cor = { 0.9, 0.7, 0.33 } },
	{ id = "valenzalisa", nome = "Rosa dos Ventos", texto = "A dourada da casa, sem nome e sem número nas costas.", cor = { 0.9, 0.7, 0.33 } },
	{ id = "vascofaixa", nome = "Faixa Clássica", texto = "Preta com a faixa branca e a cruz vermelha.", cor = { 0.72, 0.08, 0.13 } },
	{ id = "jeca", nome = "Joinville Tricolor", texto = "Preta com a faixa vermelha no peito e as duas estrelas.", cor = { 0.85, 0.12, 0.13 } },
	{ id = "jecb", nome = "Joinville Branca", texto = "Branca de listras finas, com o escudo tricolor.", cor = { 0.85, 0.12, 0.13 } },
	{ id = "jecc", nome = "Joinville Raiz", texto = "Listras largas vermelhas e o nome da cidade no peito.", cor = { 0.85, 0.12, 0.13 } },
	{ id = "brasil_1", nome = "Brasil amarela", texto = "Titular 2026 (amarela)", cor = { 0.98, 0.87, 0.24 } },
	{ id = "brasil_2", nome = "Brasil azul", texto = "Reserva 2026 (azul Jordan)", cor = { 0.16, 0.20, 0.63 } },
	{ id = "brasil_3", nome = "Brasil preta", texto = "Preta e verde", cor = { 0.16, 0.16, 0.16 } },
	{ id = "athletic_1", nome = "Athletic Club titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "athletic_2", nome = "Athletic Club reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "athletico_1", nome = "Athletico-PR titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "athletico_2", nome = "Athletico-PR reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "atleticogo_1", nome = "Atlético-GO titular", texto = "Uniforme titular 2026/2027.", cor = { 0.84, 0.16, 0.16 } },
	{ id = "atleticogo_2", nome = "Atlético-GO reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "atleticomg_1", nome = "Atlético-MG titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "atleticomg_2", nome = "Atlético-MG reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "bahia_1", nome = "Bahia titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "bahia_2", nome = "Bahia reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.16, 0.24, 0.59 } },
	{ id = "botafogo_1", nome = "Botafogo titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "botafogo_2", nome = "Botafogo reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.17, 0.17, 0.19 } },
	{ id = "botafogosp_1", nome = "Botafogo-SP titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "botafogosp_2", nome = "Botafogo-SP reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "bragantino_1", nome = "Bragantino titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "bragantino_2", nome = "Bragantino reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.20, 0.16, 0.16 } },
	{ id = "ceara_1", nome = "Ceará titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "ceara_2", nome = "Ceará reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "chapecoense_1", nome = "Chapecoense titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.42, 0.26 } },
	{ id = "chapecoense_2", nome = "Chapecoense reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "corinthians_1", nome = "Corinthians titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.93, 0.89 } },
	{ id = "corinthians_2", nome = "Corinthians reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "coritiba_1", nome = "Coritiba titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "coritiba_2", nome = "Coritiba reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.16, 0.35, 0.24 } },
	{ id = "crb_1", nome = "CRB titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "crb_2", nome = "CRB reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.81, 0.16, 0.16 } },
	{ id = "criciuma_1", nome = "Criciúma titular", texto = "Uniforme titular 2026/2027.", cor = { 0.98, 0.73, 0.16 } },
	{ id = "criciuma_2", nome = "Criciúma reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "cruzeiro_1", nome = "Cruzeiro titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.27, 0.75 } },
	{ id = "cruzeiro_2", nome = "Cruzeiro reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "cuiaba_1", nome = "Cuiabá titular", texto = "Uniforme titular 2026/2027.", cor = { 0.99, 0.79, 0.16 } },
	{ id = "cuiaba_2", nome = "Cuiabá reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "ferroviaria_1", nome = "Ferroviária titular", texto = "Uniforme titular 2026/2027.", cor = { 0.34, 0.16, 0.16 } },
	{ id = "ferroviaria_2", nome = "Ferroviária reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "flamengo_1", nome = "Flamengo titular", texto = "Uniforme titular 2026/2027.", cor = { 0.78, 0.16, 0.16 } },
	{ id = "flamengo_2", nome = "Flamengo reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "fluminense_1", nome = "Fluminense titular", texto = "Uniforme titular 2026/2027.", cor = { 0.50, 0.16, 0.19 } },
	{ id = "fluminense_2", nome = "Fluminense reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "fortaleza_1", nome = "Fortaleza titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.29, 0.67 } },
	{ id = "fortaleza_2", nome = "Fortaleza reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.93, 0.89, 0.81 } },
	{ id = "goias_1", nome = "Goiás titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.36, 0.22 } },
	{ id = "goias_2", nome = "Goiás reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "gremio_1", nome = "Grêmio titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.56, 0.84 } },
	{ id = "gremio_2", nome = "Grêmio reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.59, 0.81, 0.94 } },
	{ id = "interlimeira_1", nome = "Inter de Limeira titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "interlimeira_2", nome = "Inter de Limeira reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "internacional_1", nome = "Internacional titular", texto = "Uniforme titular 2026/2027.", cor = { 0.83, 0.16, 0.16 } },
	{ id = "internacional_2", nome = "Internacional reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "juventude_1", nome = "Juventude titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.53, 0.29 } },
	{ id = "juventude_2", nome = "Juventude reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "maringa_1", nome = "Maringá titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.20, 0.18 } },
	{ id = "maringa_2", nome = "Maringá reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "mirassol_1", nome = "Mirassol titular", texto = "Uniforme titular 2026/2027.", cor = { 0.98, 0.84, 0.16 } },
	{ id = "mirassol_2", nome = "Mirassol reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "nautico_1", nome = "Náutico titular", texto = "Uniforme titular 2026/2027.", cor = { 0.80, 0.16, 0.16 } },
	{ id = "nautico_2", nome = "Náutico reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "novorizontino_1", nome = "Novorizontino titular", texto = "Uniforme titular 2026/2027.", cor = { 0.96, 0.70, 0.16 } },
	{ id = "novorizontino_2", nome = "Novorizontino reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "operario_1", nome = "Operário-PR titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "operario_2", nome = "Operário-PR reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "palmeiras_1", nome = "Palmeiras titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.36, 0.23 } },
	{ id = "palmeiras_2", nome = "Palmeiras reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "remo_1", nome = "Remo titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.25 } },
	{ id = "remo_2", nome = "Remo reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.89, 0.85, 0.75 } },
	{ id = "santacruz_1", nome = "Santa Cruz titular", texto = "Uniforme titular 2026/2027.", cor = { 0.81, 0.16, 0.16 } },
	{ id = "santacruz_2", nome = "Santa Cruz reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.94, 0.93, 0.89 } },
	{ id = "santos_1", nome = "Santos titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "santos_2", nome = "Santos reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "saobernardo_1", nome = "São Bernardo titular", texto = "Uniforme titular 2026/2027.", cor = { 0.98, 0.85, 0.16 } },
	{ id = "saobernardo_2", nome = "São Bernardo reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "saopaulo_1", nome = "São Paulo titular", texto = "Uniforme titular 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "saopaulo_2", nome = "São Paulo reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.89, 0.16, 0.16 } },
	{ id = "sport_1", nome = "Sport titular", texto = "Uniforme titular 2026/2027.", cor = { 0.84, 0.16, 0.16 } },
	{ id = "sport_2", nome = "Sport reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.80, 0.66, 0.35 } },
	{ id = "vilanova_1", nome = "Vila Nova titular", texto = "Uniforme titular 2026/2027.", cor = { 0.85, 0.16, 0.16 } },
	{ id = "vilanova_2", nome = "Vila Nova reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
	{ id = "vitoria_1", nome = "Vitória titular", texto = "Uniforme titular 2026/2027.", cor = { 0.16, 0.16, 0.16 } },
	{ id = "vitoria_2", nome = "Vitória reserva", texto = "Uniforme reserva 2026/2027.", cor = { 0.95, 0.95, 0.96 } },
}

local function call(nome, sig, ...) return pcall(N.call, nome, sig, ...) end
local function log(s) vise.log("[valenza] " .. s) end
local function agora() return vise.time.clock() end

-- ---- registro das peças --------------------------------------------------------------------------
local prontas, registraEm = false, 0
for _, p in ipairs(PECAS) do
	p.hash = {}
	for corte, c in pairs(CORTES) do
		p.hash[corte] = vise.joaat("vise_wear_" .. p.id .. "_" .. corte)
		R.peca(p.hash[corte], corte, c.quem)
	end
end
-- Comprar, guardar e vestir são da própria loja: a ficha de cada camisa já está nos arquivos do jogo, então o jogador pode
-- ter todas. O registro só serve para a camisa aparecer também no guarda-roupa do jogo, e tem dois limites: o VISE aceita
-- 256 peças e copia uma tabela de 3 MB a cada leva (com preço, mais 1 MB por peça). Por isso o registro é
-- só das que o jogador tem, sem preço, várias por quadro e com a loja fechada.
local FOLGA, TETO = 120, 250 -- MB que ficam sempre para o jogo; peças registradas no máximo
local feitas, ordem, fila, naFila = {}, {}, {}, {}
local PECA = {}
for _, p in ipairs(PECAS) do
	for corte, c in pairs(CORTES) do PECA[p.id .. "_" .. corte] = { p = p, c = c, id = p.id .. "_" .. corte, hash = p.hash[corte] } end
end
local function memoria()
	local ok, mb = call("VISE::_GAME_MEMORY", "->i32")
	return ok and type(mb) == "number" and mb >= 0 and mb or nil
end
local function pede(id)
	if naFila[id] or not PECA[id] then return end
	naFila[id], prontas = true, false
	fila[#fila + 1] = PECA[id]
end
for _, corte in ipairs({ "jason", "crop", "justa", "lucia" }) do -- sempre na mesma ordem
	for _, p in ipairs(PECAS) do
		local id = p.id .. "_" .. corte
		if G.tem(id) or G.pendente(id) then pede(id) end
	end
end
local function registra(dt)
	registraEm = registraEm - dt
	if prontas or registraEm > 0 then return end
	local mb = memoria()
	if #fila > 0 and (#ordem >= TETO or mb and mb < FOLGA) then
		log(#fila .. " camisa(s) só no Valenza Store por enquanto; registradas: " .. #ordem .. ", memória livre: " .. tostring(mb) .. " MB")
		registraEm = 60
		return
	end
	local recusou = 0
	for _ = 1, min(10, #fila, TETO - #ordem) do
		local f = table.remove(fila, 1)
		local id = f.id
		local ok, r = Loja.register_item({ id = id, name = f.p.nome, template = f.c.modelo, slot = f.c.slot, section = "T-Shirts", protagonist = f.c.quem, preload = G.tem(id) or G.pendente(id) })
		local certo = false
		if ok and r and r.live then
			-- a ficha própria (corte original com a estampa nova) no lugar da ficha do modelo
			local okk, k = call("VISE::_ITEM_OWN_KIT", "u64->i32", r.hash)
			-- só no Valenza Store: fora das araras das outras lojas, mas continua no guarda-roupa
			call("VISE::_STORE_ITEM_SHOW", "u64,u64->i32", r.hash, 0)
			certo = okk and k == 1
			if not certo then T.registra("ficha", "a ficha própria de " .. id .. " ainda não entrou: " .. tostring(k)) end
		else
			T.registra("item", id .. " esperando o jogo: " .. tostring(ok and "na fila" or r))
		end
		if certo then feitas[id] = true ordem[#ordem + 1] = f else recusou = recusou + 1 fila[#fila + 1] = f end
	end
	if #fila == 0 then
		prontas = true
		log("camisas no guarda-roupa do jogo: " .. #ordem .. "; memória livre: " .. tostring(memoria() or "?") .. " MB")
	elseif recusou > 0 then registraEm = 1 end
end

-- ---- jogador -------------------------------------------------------------------------------------
local P = { x = 0, y = 0, z = 0 }
local function leJogador()
	local ok, p = call("PLAYER::PLAYER_PED_ID", "->h")
	if not ok or p == nil or N.handle_valid(p) ~= true then P.ped = nil return false end
	P.ped = p
	local okc, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)
	if not okc or type(x) ~= "number" then return false end
	P.x, P.y, P.z = x, y, z
	local okm, morto = call("ENTITY::IS_ENTITY_DEAD", "h->b", p)
	P.morto = okm and morto == true
	local okv, dentro = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", p, false)
	P.carro = okv and dentro == true
	local okh, h = call("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
	P.corpo = okh and DONO[h] or nil
	return true
end
local function longe()
	local menor = nil
	for _, a in ipairs(ARARAS) do
		local dx, dy = P.x - a.x, P.y - a.y
		local d = math.sqrt(dx * dx + dy * dy)
		if not menor or d < menor then menor, PONTO = d, a end
	end
	return menor, math.abs(P.z - PONTO.z)
end

local vestida, vesteEm = nil, 0 -- hash da nossa peça no corpo
local function vestidaAgora()
	if agora() >= vesteEm and not R.ocupado() then
		vesteEm, vestida = agora() + 0.7, R.vestida(P.ped)
	end
	return vestida
end

-- ---- compra --------------------------------------------------------------------------------------
local recado, recadoAte, recadoCor = "", 0, COR.claro
local function diz(s, cor) recado, recadoAte, recadoCor = s, agora() + 4, cor or COR.claro log("aviso: " .. s) end
local MOTIVO = {
	["not enough cash"] = "Dinheiro insuficiente.",
	["item not ready"] = "A peça ainda está carregando. Tente em alguns segundos.",
	["wrong protagonist"] = "Essa peça é do outro personagem.",
}
local tirouEm = nil -- acabou de tirar: não mostra a prévia da mesma peça por cima
local function usa(p, corte)
	if R.ocupado() then return end
	local id, hash = p.id .. "_" .. corte, p.hash[corte]
	local ped, nova = P.ped, false
	local nao = R.impede(ped)
	if nao then
		log("não dá para vestir: " .. nao)
		diz(nao == R.INTEIRA and "Vista uma parte de baixo no lugar da roupa inteiriça." or "Trocar de roupa falhou. Reinicie o jogo.", COR.amarelo)
		return
	end
	local provisoria = L.fuga and not G.tem(id) -- procurado: leva de graça, só no corpo, sem ir para o guarda-roupa
	if not provisoria and not G.tem(id) then
		local ok, r = G.compraMinha(id, PRECO)
		if not ok then diz(r, COR.vermelho) return end
		pede(id) -- entra no guarda-roupa do jogo quando a loja fechar
		nova = true
	elseif vestidaAgora() == hash then
		local ok, r = R.tira(ped, hash, CORTES[corte].modelo, function(foi)
			vesteEm = 0
			diz(foi and "Peça guardada no guarda-roupa." or "O jogo não deixou trocar agora.", foi and COR.claro or COR.amarelo)
		end)
		if not ok then log("tirar: " .. tostring(r)) diz("O jogo não deixou trocar agora.", COR.amarelo) end
		R.esquece()
		tirouEm = hash
		return
	end
	if provisoria then
		local ok, r = R.veste(ped, hash, true, function(foi)
			vesteEm = 0
			diz(foi and "Roupa provisória vestida." or "O jogo não deixou vestir agora.", foi and COR.verde or COR.amarelo)
		end, true)
		if not ok then log("provisória: " .. tostring(r)) diz("O jogo não deixou vestir agora.", COR.amarelo) end
		return
	end
	local ok, r = R.veste(ped, hash, true, function(foi)
		vesteEm = 0
		if foi then vestida = hash diz(nova and "Comprada! Já está vestida." or "Vestida.", COR.verde)
		else diz(nova and "Comprada. Vista pelo guarda-roupa." or "O jogo não deixou vestir agora.", COR.amarelo) end
	end)
	if not ok and R.quebrou then diz("Comprada. Reinicie o jogo para vestir.", COR.amarelo)
	elseif not ok and not feitas[id] then
		log("vestir: " .. tostring(r))
		diz("O jogo não deixou vestir agora. A camisa já é sua.", COR.amarelo)
	elseif not ok then -- o caminho antigo, pela biblioteca do VISE
		log("vestir pelo VISE: " .. tostring(r))
		local ok2, r2 = Loja.equip_item(id)
		diz(ok2 and (nova and "Comprada! Já está vestida." or "Vestida.") or "O jogo não deixou vestir agora.", ok2 and COR.verde or COR.amarelo)
		if not ok2 then log("vestir: " .. tostring(r2)) end
	end
	vesteEm = 0
end

-- põe no guarda-roupa do jogo, uma por vez, as compradas que ainda não estão lá
local vistas, vistasDe, vistasEm = {}, nil, 0
local function guardaRoupa(t)
	if vistasDe ~= P.ped then vistas, vistasDe, vistasEm = {}, P.ped, t + 3 return end
	if t < vistasEm or R.ocupado() then return end
	vistasEm = t + 0.1
	for _, f in ipairs(ordem) do
		if not vistas[f.id] and f.c.quem == P.corpo.quem and G.tem(f.id) then
			vistas[f.id] = true
			local ok, tem = call("VISE::_WARDROBE_HAS_ITEM", "u32,u32->b", 0, f.hash)
			if ok and tem ~= true then
				local okg, e = Loja.grant_item(f.id)
				if okg then
					log("no guarda-roupa: " .. f.id)
					if R.vestida(P.ped) == f.hash then R.marcaVestida(P.ped, f.hash) end
				else log("guarda-roupa esperando: " .. f.id .. ": " .. tostring(e)) vistas[f.id], vistasEm = nil, t + 20 end
			end
			return
		end
	end
	vistasEm = t + 1
end

-- presente: quem está comprando paga, a peça vai para o guarda-roupa do outro
local function da(p, corte, para)
	local id = p.id .. "_" .. corte
	local ok, s = G.compra(id, p.nome, para, PRECO)
	if ok then pede(id) end
	diz(s, ok and COR.verde or COR.amarelo)
end
local function pecaDe(id) -- nome e dono de uma peça da fila de presentes
	return PECA[id] and PECA[id].p.nome, PECA[id] and PECA[id].c.quem
end

-- ---- tela ----------------------------------------------------------------------------------------
local aberta, sel, topo = false, 1, 0
local aba = { jason = 1, lucia = 1 }
local abriu, mudou = 0, 0 -- quando a tela abriu e quando a escolha mudou, para a entrada suave
local presente = false -- comprando para o outro
local DE = { jason = DONO[JASON], lucia = DONO[LUCIA] }
local function alvo() return presente and DE[G.QUEM[P.corpo.quem].outro] or P.corpo end -- de quem é o guarda-roupa mostrado
local function corte() local a = alvo() return a.abas[aba[a.quem]] end

-- ---- provador: câmera de frente para o personagem, como na seleção de roupas do jogo ----
-- A câmera fica do lado em que a do jogo já estava, desvia de parede e arara, e o personagem vira para ela.
local FOV, cam = 40, nil
local function fechaCamera()
	V.solta()
	if not cam then return end
	call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
	call("CAMERA::DESTROY_CAM", "i32,b->", cam.id, false)
	cam = nil
end
local function numero(nome, sig, ...)
	local ok, v = call(nome, sig, ...)
	return ok and type(v) == "number" and v == v and v or nil
end
local function abreCamera()
	fechaCamera()
	local rumo = numero("ENTITY::GET_ENTITY_HEADING", "h->f32", P.ped) or 0
	local ang, dist = rumo + math.pi, 2.6
	local ok, gx, gy = call("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
	if ok and type(gx) == "number" and type(gy) == "number" then
		local dx, dy = gx - P.x, gy - P.y
		local d = math.sqrt(dx * dx + dy * dy)
		if d > 0.7 and d < 12 then ang, dist = math.atan2(-dx, dy), T.clamp(d, 1.7, 2.6) end
	end
	ang, dist = V.angulo(P.ped, P, ang, dist)
	local okc, id = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"), P.x, P.y, P.z + 1, 0, 0, 0, FOV, true, 2)
	if not okc or type(id) ~= "number" or id <= 0 then log("câmera recusada: " .. tostring(id)) return end
	local vira = (ang - rumo + math.pi) % (2 * math.pi) - math.pi
	cam = { id = id, ang = ang, d = dist, rumo = rumo, vira = vira, t = 0, giro = 0, vel = 0, meio = M.centro(presente), desce = M.desce, x = P.x, y = P.y, z = P.z }
	call("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, true)
	call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
end
local function passaCamera(dt)
	if not cam then return end
	cam.t = cam.t + dt
	local mx = T.olhar()
	cam.vel = cam.vel + ((math.abs(mx) > 0.08 and mx or 0) - cam.vel) * min(1, dt * 10) -- arranca e para macio
	cam.giro = cam.giro + cam.vel * dt * 3
	local e = min(1, cam.t / 0.45)
	e = e * e * (3 - 2 * e)
	local novo = cam.rumo + cam.vira * e + cam.giro
	if novo ~= cam.posto then cam.posto = novo call("ENTITY::SET_ENTITY_HEADING", "h,f32->", P.ped, (novo + math.pi) % (2 * math.pi) - math.pi) end
	-- o personagem aparece no meio do espaço que o painel deixa livre
	local k = min(1, dt * 8)
	cam.meio, cam.desce = cam.meio + (M.centro(presente) - cam.meio) * k, cam.desce + (M.desce - cam.desce) * k
	local centro = 2 * cam.meio / T.LT - 1
	local desvio = math.atan(centro * math.tan(math.rad(FOV) / 2) * T.LT / 1080)
	local cx, cy, cz = cam.x - math.sin(cam.ang) * cam.d, cam.y + math.cos(cam.ang) * cam.d, cam.z + 0.45
	V.passa(P.ped, cam, cx, cy, dt)
	call("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam.id, cx, cy, cz, false)
	call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam.id, math.atan2(-0.27 - cam.desce, cam.d), 0, cam.ang + math.pi + desvio, 2, false)
end
local function controle(livre) if livre then L.solta(agora()) else L.prende(agora()) end end
local travaAte = 0 -- depois de sair, o jogo só volta a ouvir as teclas quando as teclas da loja forem soltas
local function fecha()
	aberta = false
	travaAte = agora() + 0.2
	fechaCamera()
	R.fechaPrevia(P.ped)
	T.engole()
end
local function vai(n)
	n = (n - 1) % #PECAS + 1 -- da última volta para a primeira
	if n ~= sel then sel, mudou = n, agora() end
	local v = M
	local l = floor((sel - 1) / v.col)
	if l < topo then topo = l elseif l >= topo + v.lin then topo = l - v.lin + 1 end
end
local pediu, perdoou, precisa = {}, {}, false -- se o jogo recusar a prévia sem registro, o corte inteiro entra de uma vez
local function passaTela(dt)
	T.trava()
	if L.fechada then fecha() return end -- sem aviso, como as outras araras
	if L.fuga and presente then presente, mudou = false, agora() end
	if T.apertou("voltar") then fecha() return end
	if T.apertou("esq") then vai(sel - 1) end
	if T.apertou("dir") then vai(sel + 1) end
	if T.apertou("cima") and sel > M.col then vai(sel - M.col) end
	if T.apertou("baixo") and floor((sel - 1) / M.col) < floor((#PECAS - 1) / M.col) then vai(min(sel + M.col, #PECAS)) end
	local a = alvo()
	if T.apertou("aba") and #a.abas > 1 then aba[a.quem] = aba[a.quem] % #a.abas + 1 mudou = agora() end
	if T.apertou("presente") and not L.fuga and not R.ocupado() then
		presente, mudou = not presente, agora()
		if presente then R.tiraPrevia(P.ped) end
	elseif T.apertou("ok") then
		if presente then da(PECAS[sel], corte(), a.quem) else usa(PECAS[sel], corte()) end
	end
	passaCamera(dt)
	-- a escolhida aparece no corpo assim que a seleção para um instante
	local h = PECAS[sel].hash[corte()]
	if tirouEm ~= h then tirouEm = nil end
	if aberta and not presente and cam and not tirouEm and agora() - mudou > 0.16 then
		local id = PECAS[sel].id .. "_" .. corte()
		if R.falhou(h) and not feitas[id] and not pediu[corte()] then
			pediu[corte()], precisa = true, true
			log("prévia sem registro recusada: registrando o corte " .. corte())
			for _, p in ipairs(PECAS) do pede(p.id .. "_" .. corte()) end
		end
		if R.falhou(h) and feitas[id] and not perdoou[id] then perdoou[id] = true R.perdoa(h) end
		R.previa(P.ped, h)
	end
end
local function suave(t) t = max(0, min(1, t)) return 1 - (1 - t) ^ 3 end

local function desenhaTela()
	local a, cor, no = alvo(), corte(), not presente and vestidaAgora() or nil
	local ent = suave((agora() - abriu) / 0.28)
	T.alfa = ent
	local cx, m = T.LT / 2, suave((agora() - mudou) / 0.22)
	if presente or not (cam and R.podePrevia()) then -- presente, ou sem prévia no corpo: as fotos da peça
		local k, cy
		cx, cy, k = M.fotos(presente)
		if not presente then T.caixa(0, 0, T.LT, 1080, COR.fundo, 0.34) end
		T.forma("brilho", cx - 860 * k, cy - 620 * k, 1720 * k, 1240 * k, COR.fundo, 0.8)
		T.foto(cor, sel, true, cx + (10 + 40 * (1 - m)) * k, cy - 295 * k, 540 * k, 0.35 + 0.65 * m)
		T.foto(cor, sel, false, cx - (550 + 40 * (1 - m)) * k, cy - 335 * k, 700 * k, m)
	end
	local p = PECAS[sel]
	local function tem(q) local id = q.id .. "_" .. cor return G.tem(id) or presente and G.pendente(id) end
	local minha = tem(p)
	local vestindo = no ~= nil and no == p.hash[cor] and (minha or L.fuga) -- a provisória, passada a fuga, pode ser comprada
	local pega = L.fuga and not minha
	local quem = presente and G.QUEM[a.quem] or nil
	M.desenha({
		pecas = PECAS, sel = sel, topo = topo, corte = cor, abas = a.nomes or {}, aba = aba[a.quem], ent = ent, m = m, no = no, tem = tem, p = p,
		vestindo = vestindo, apagado = vestindo or presente and minha, presente = quem and quem.para,
		estado = vestindo and "No corpo" or presente and minha and quem.ele .. " já tem" or minha and "Já é sua" or pega and "Provisória" or T.dinheiro(PRECO),
		acao = R.vestindo() and "VESTINDO..." or presente and (minha and "ESCOLHA OUTRA" or "DAR DE PRESENTE") or vestindo and "TIRAR" or minha and "VESTIR" or pega and "PEGAR" or "COMPRAR E VESTIR",
	}, M)
	-- aviso e teclas
	if agora() < recadoAte then
		local w = T.mede(recado, 32) + 56
		local s = min(1, (recadoAte - agora()) / 0.3)
		local ax = M.avisoX()
		T.barra(ax - w / 2, M.avisoY, w, 54, COR.fundo, 0.92 * s)
		T.caixa(ax - w / 2, M.avisoY + 10, 4, 34, recadoCor, s)
		T.texto(recado, ax, M.avisoY + 8, 32, recadoCor, "c", nil, s)
	end
	local g = T.controle
	local dicas = { { g and "D-pad" or M.teclas, "Escolher" } }
	if #a.abas > 1 then dicas[#dicas + 1] = { g and "LB" or "TAB", "Corte" } end
	if cam then dicas[#dicas + 1] = { g and "R" or "J L", "Girar" } end
	if not (presente and minha) then dicas[#dicas + 1] = { g and "A" or "Enter", presente and "Presentear" or vestindo and "Tirar" or minha and "Vestir" or pega and "Pegar" or "Comprar" } end
	if not L.fuga then dicas[#dicas + 1] = { g and "Y" or "P", presente and "Comprar para mim" or "Presente" } end
	dicas[#dicas + 1] = { g and "B" or "R", "Sair" }
	T.teclas(dicas, M.x, 1006)
end

-- ---- na rua --------------------------------------------------------------------------------------
-- O F é o do próprio jogo, na frente da nossa camisa da parede. Se o jogo recusar, volta a tecla E com aviso.
local TEXTO_F, F_VEJO, F_SOME = "CAMISAS DE TIMES PARA LUCIA E JASON", 4, 5
local botao, botaoDe, botaoEm, semBotao = nil, nil, 0, 0
local function tiraBotao()
	if botao then pcall(Botao.remove, botao) end
	botao, botaoDe = nil, nil
end
local function passaBotao(d, dz) -- diz true quando o F foi apertado
	local a = PONTO
	if botao and (botaoDe ~= a or d > F_SOME or dz > 2.5) then tiraBotao() end
	if botao and agora() >= botaoEm then -- o jogo joga fora o F ao carregar um save
		botaoEm = agora() + 1
		if not Botao.exists(botao) then tiraBotao() end
	end
	if not botao and d < F_VEJO and dz < 2.5 and agora() >= botaoEm then
		botaoEm = agora() + 1
		local ok, id, erro = pcall(Botao.at, a.fx, a.fy, a.z + 1.5, TEXTO_F)
		if ok and type(id) == "number" then
			if erro then log("F sem as palavras: " .. tostring(erro)) pcall(Botao.remove, id) semBotao = semBotao + 1
			else botao, botaoDe, semBotao = id, a, 0 end
		else
			semBotao = semBotao + 1
			T.registra("botao", "o jogo não fez o F: " .. tostring(ok and erro or id))
		end
	end
	return botao ~= nil and Botao.pressed(botao) and d < 3
end

local perto = false
local function naRua()
	local d, dz = longe()
	local livre = not P.carro and not P.morto and P.corpo ~= nil
	perto = d < ALCANCE and dz < 2.5 and livre
	if not livre or L.fechada then tiraBotao() return end
	local f
	if L.fuga then -- procurado, o jogo não atende o F comum: a loja mostra e lê o dela
		tiraBotao()
		f = perto and (T.apertou("mudaY") or T.controle and T.apertou("presente"))
	else f = passaBotao(d, dz) end
	if not perto and not f then return end
	local g = vise.gameui
	if type(g) == "table" and type(g.phone) == "table" and type(g.phone.is_open) == "function" then
		local ok, a = pcall(g.phone.is_open)
		if ok and a == true then perto = false return end
	end
	if f or semBotao >= 3 and T.apertou("abre") then tiraBotao() botaoEm = agora() + 0.5 aberta, presente, sel, topo, vesteEm, abriu, mudou = true, false, 1, 0, 0, agora(), agora() T.engole() log("loja aberta com " .. P.corpo.quem) if R.guarda(P.ped) then abreCamera() passaCamera(0.001) end end
end
-- de longe nada aparece; dentro da loja, sem parede no meio, só um cabide pequeno que surge aos poucos
local PERTO, vejo, vejoEm, brilho = 7, false, 0, 0
local function desenhaRua(d, dt)
	if L.fechada then brilho = 0 return end -- fechada: nada na tela, como as outras araras
	if perto then
		brilho = 0
		if semBotao < 3 and not L.fuga then return end
		local l = { L.fuga and { T.controle and "Y" or "F", "Pegar roupa provisória" } or { "E", "Abrir o Valenza Store" } }
		local w = T.largura(l) + 44
		T.barra(T.LT / 2 - w / 2, 966, w, 58, COR.fundo, 0.8)
		T.teclas(l, T.LT / 2, 976, "c")
		return
	end
	local dz = abs(P.z - PONTO.z)
	if d < PERTO and dz < 2.5 and not P.carro and not P.morto then
		if agora() >= vejoEm then
			vejoEm = agora() + 0.25
			vejo = V.semParede(P.ped, P.x, P.y, P.z + 0.5, PONTO.x, PONTO.y, PONTO.z + 0.5)
		end
	else vejo = false end
	brilho = max(0, min(1, brilho + (vejo and dt or -dt) * 3))
	if brilho <= 0 then return end
	local x, y = T.projeta(PONTO.ax, PONTO.ay, PONTO.z + 1.35)
	if x then T.forma("cabide", x - 14, y - 14, 28, 28, COR.claro, 0.6 * brilho * min(1, (PERTO - d) / 2 + 0.3)) end
end

-- ---- ícone no mapa -------------------------------------------------------------------------------
-- O jogo desenha o ícone também no cenário, por cima de tudo. Por isso ele sai quando o jogador chega perto e volta
-- quando se afasta; com o mapa aberto (jogo pausado) está sempre lá.
local MAPA_SAI, MAPA_VOLTA = 30, 36
local ponto, mapaEm, estilo = {}, { 3, 3, 3, 3 }, nil
local function silhueta(n, folga, r) -- quadrado de cantos redondos, o mesmo contorno do mapa.png
	local o, nada, cheio = {}, "\0\0\0\0", "\255\255\255\255"
	for y = 0, n - 1 do
		local dy = max(folga + r - y - 0.5, y + 0.5 - (n - folga - r), 0)
		local l = n / 2
		if y >= folga and y < n - folga then l = folga + (dy > 0 and floor(r - math.sqrt(max(0, r * r - dy * dy)) + 0.5) or 0) end
		o[#o + 1] = string.rep(nada, l) .. string.rep(cheio, n - 2 * l) .. string.rep(nada, l)
	end
	return table.concat(o)
end
local function fazEstilo()
	local img, erro
	-- o contorno próprio exige shape = "silhouette"; sem isso o VISE responde invalid_arg (visto no jogo)
	for _, o in ipairs({
		{ image = "valenza_store/mapa.png", fit = "cover", shape = "silhouette", mask_rgba = silhueta(128, 3, 29), mask_width = 128, mask_height = 128 },
		{ image = "valenza_store/mapa.png", fit = "cover", shape = "rounded", ground = 0xF0B848 },
		{ image = "valenza_store/mapa.png", fit = "cover", shape = "circle", rim = 4, rim_color = 0x120E0A },
	}) do
		local ok, i, e = pcall(GameUI.map.sprite, "valenza_store", o)
		if ok and type(i) == "number" then img = i log("ícone do mapa: " .. o.shape) break end
		erro = tostring(ok and e or i)
		log("ícone do mapa recusado (" .. o.shape .. "): " .. erro)
	end
	if not img then return end
	local ok, e = pcall(GameUI.map.style, "valenza_store", { sprite = img, size = 1 })
	if ok and type(e) == "number" then estilo = e end
end
local function tiraPonto(i)
	if not ponto[i] then return end
	local ok, foi = pcall(GameUI.map.remove_blip, ponto[i])
	if ok and foi ~= false then ponto[i] = nil end
end
local function mapaLoja(a, i, dt, perto_)
	mapaEm[i] = mapaEm[i] - dt
	if perto_ then
		if ponto[i] and mapaEm[i] <= 9.5 then tiraPonto(i) mapaEm[i] = ponto[i] and 10 or 0 end
		return
	end
	if mapaEm[i] > 0 then return end
	mapaEm[i] = 10
	if ponto[i] then
		local ok, x, y = call("MAP::GET_BLIP_COORDS", "i32->v3", ponto[i])
		if not ok or not (x == 0 and y == 0) then return end
		ponto[i] = nil
	end
	if not estilo then fazEstilo() end
	local ok, id, e = pcall(GameUI.map.blip, { x = a.x, y = a.y, z = a.z }, { text = NOME, style = estilo })
	if ok and type(id) == "number" then ponto[i] = id T.registra("mapaok" .. i, "ponto no mapa criado: loja " .. i) else T.registra("mapa", "sem ponto no mapa: " .. tostring(ok and e or id)) end
end
local function mapa(dt, pausado)
	if type(GameUI) ~= "table" or type(GameUI.map) ~= "table" then return end
	local d = longe()
	for i = 1, 4 do mapaLoja(ARARAS[2 * i - 1], i, dt, not pausado and i == PONTO.loja and d < (ponto[i] and MAPA_SAI or MAPA_VOLTA)) end
end

local parouEm, relogio, medeEm = 0, nil, 0
local function quadro(dt)
	if not N.available() then return end
	if not (dt > 0) or dt > 0.25 then dt = 1 / 30 end
	local t = agora()
	local okt, ms = call("MISC::GET_GAME_TIMER", "->i32") -- jogo pausado: o relógio dele para
	if okt and ms ~= relogio then relogio, parouEm = ms, t end
	if okt and t - parouEm > 0.4 then if P.ped then mapa(dt, true) end return end
	local antesPed = P.ped
	if not leJogador() then if aberta then P.ped = antesPed aberta = false fechaCamera() R.desfazJa() P.ped = nil end controle(true) tiraBotao() R.larga() return end
	if aberta and antesPed ~= P.ped then aberta = false fechaCamera() R.desfazJa() end
	if not aberta or precisa then registra(dt) end
	mapa(dt)
	R.passa(dt)
	G.passa(dt, P.corpo and P.corpo.quem, pecaDe, not aberta and not P.carro and not P.morto)
	if P.corpo and not aberta and not P.carro and not P.morto then R.vigia(P.ped, P.corpo.quem, t) guardaRoupa(t) end
	local d = longe()
	if d > 60 then
		if aberta then fecha() end
		controle(true)
		perto = false
		tiraBotao()
		T.limpa(true)
		return
	end
	T.le(dt)
	L.passa(P.ped, PONTO, d, abs(P.z - PONTO.z), t)
	if t > medeEm then medeEm = t + 5 T.medeTela() end
	if aberta and (P.morto or not P.corpo or P.carro) then fecha() end
	if not aberta and agora() < travaAte then
		if not T.soltou() then travaAte = agora() + 0.2 end
		T.trava()
	end
	if aberta then passaTela(dt) else naRua() T.limpa(false) end
	controle(not aberta and agora() >= travaAte)
	T.quadro()
	local ok, e = pcall(function() if aberta then desenhaTela() else desenhaRua(d, dt) end end)
	if not ok then T.registra("desenho", "erro no desenho: " .. tostring(e)) end
end
vise.on_tick(function(dt)
	local ok, e = pcall(quadro, dt)
	if ok then return end
	T.registra("quadro", "erro no quadro: " .. tostring(e)) -- nunca deixar o jogador sem teclas ou preso na câmera
	aberta = false
	pcall(L.larga)
	pcall(fechaCamera)
	pcall(R.desfazJa)
end)
vise.on_unload(function(motivo)
	if motivo == "shutdown" then return end
	pcall(L.larga)
	pcall(function()
		fechaCamera()
		R.desfazJa()
		tiraBotao()
		for i = 1, 4 do tiraPonto(i) end
		G.fim()
		T.limpa(true)
	end)
end)
log("carregada: " .. #PECAS .. " estampas no catálogo")
