-- Valenza Store: desenho na tela e leitura das teclas (versão enxuta da tela da concessionária).
-- Usa a chamada de imagem do próprio jogo, dentro do quadro. A camada do VISE (vise.ui.on_hud) não serve: com
-- geração de quadros ligada ela é desligada e nada aparece. Medidas: tela de 1080 de altura, largura pela proporção.
local A = require("valenza_letras")
local T = {}
local floor, max, min = math.floor, math.max, math.min

local NS = "0x9F47B86CD5A28148" -- GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV
local LIMITE = 300              -- a lista do jogo aguenta 400 por quadro, somando todos os mods
local PASTA = "valenza_store/"
T.LT = 1920                     -- largura da tela
T.alfa = 1                      -- transparência geral
T.nosDesenhos, T.cortados = 0, 0

T.COR = {
	fundo = { 0.055, 0.053, 0.06 }, claro = { 1, 0.985, 0.96 }, tinta = { 0.075, 0.07, 0.075 }, cinza = { 0.66, 0.65, 0.64 }, preto = { 0, 0, 0 }, branco = { 1, 1, 1 },
	ouro = { 0.9, 0.7, 0.33 }, rosa = { 0.95, 0.27, 0.53 }, verde = { 0.36, 0.89, 0.6 }, amarelo = { 1, 0.8, 0.4 }, vermelho = { 1, 0.42, 0.42 },
}
local COR = T.COR

local ditos = {}
function T.registra(chave, texto)
	if ditos[chave] then return end
	ditos[chave] = true
	vise.log("[valenza] " .. texto)
end

-- ---- imagens -----------------------------------------------------------------------------------
-- O jogo tem pouco espaço para imagens de mods (o celular precisa dele): tudo é solto ao sair de perto da loja.
local PAGINAS = { letras = { "letras.png", A.lado, A.alto }, arte = { "arte.png", A.arte }, lado = { "lado.png", 1024, 64 } }
local FOLGA = 2 -- segundos sem uso até soltar uma foto
local chaves, tentaEm, usada = {}, {}, {}
local abriuEm = -1

local function solta(p)
	local ok, foi = pcall(vise.gameui.picture_release, chaves[p][1])
	if ok and foi == true then chaves[p] = nil return true end
	return false -- o jogo ainda está usando: tenta de novo depois
end
local function pagina(p)
	local t = vise.time.clock()
	usada[p] = t
	if chaves[p] then return chaves[p] end
	if t < (tentaEm[p] or 0) or (p ~= "letras" and p ~= "arte" and p ~= "lado" and t - abriuEm < 0.03) then return nil end -- uma foto por vez, para não dar tranco
	tentaEm[p] = t + 1
	local g = vise.gameui
	if type(g) ~= "table" or type(g.picture_load) ~= "function" then
		T.registra("imagens", "vise.gameui.picture_load não existe nesta versão do VISE")
		return nil
	end
	local nome = "valenza_" .. p
	local ok, chave, motivo = pcall(g.picture_load, PASTA .. PAGINAS[p][1], nome)
	if not ok or type(chave) ~= "string" then
		T.registra("img" .. p, "imagem " .. p .. " não carregou ainda: " .. tostring(ok and motivo or chave))
		return nil
	end
	abriuEm = t
	chaves[p] = { chave, vise.joaat(nome) }
	return chaves[p]
end
T.pagina = pagina

-- solta o que ninguém usa mais; ja = tudo agora
function T.limpa(ja)
	local t = vise.time.clock()
	for _, p in ipairs(T.abertas()) do
		if ja or t - (usada[p] or 0) > FOLGA then solta(p) end
	end
end
function T.abertas()
	local o = {}
	for p in pairs(chaves) do o[#o + 1] = p end
	return o
end

local function clamp(v, a, b) return max(a, min(b, v)) end
T.clamp = clamp

local function sprite(p, u1, v1, u2, v2, x, y, w, h, c, a)
	a = (a or 1) * T.alfa
	if a <= 0.004 or w <= 0 or h <= 0 then return end
	if T.nosDesenhos >= LIMITE then T.cortados = T.cortados + 1 return end
	local k = pagina(p)
	if not k then return end
	T.nosDesenhos = T.nosDesenhos + 1
	local lado, alto = PAGINAS[p][2], PAGINAS[p][3] or PAGINAS[p][2]
	local ok, erro = pcall(vise.native.call, NS, "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->", k[1], k[2],
		(x + w / 2) / T.LT, (y + h / 2) / 1080, w / T.LT, h / 1080, 0,
		floor(clamp(c[1], 0, 1) * 255 + 0.5), floor(clamp(c[2], 0, 1) * 255 + 0.5), floor(clamp(c[3], 0, 1) * 255 + 0.5), floor(clamp(a, 0, 1) * 255 + 0.5),
		u1 / lado, v1 / alto, u2 / lado, v2 / alto)
	if not ok then T.registra("sprite", "o jogo recusou o desenho: " .. tostring(erro)) end
end

function T.quadro() T.nosDesenhos, T.cortados, T.alfa = 0, 0, 1 end

function T.forma(nome, x, y, w, h, c, a)
	local q = A.FORMAS[nome]
	sprite("arte", q[1] + 0.5, q[2] + 0.5, q[1] + q[3] - 0.5, q[2] + q[4] - 0.5, x, y, w, h, c or COR.branco, a)
end
function T.caixa(x, y, w, h, c, a)
	local q = A.FORMAS.branco
	sprite("arte", q[1] + 4, q[2] + 4, q[1] + 12, q[2] + 12, x, y, w, h, c, a)
end
-- barra de pontas redondas: as pontas não esticam junto com o meio
function T.barra(x, y, w, h, c, a, nome)
	local q = A.FORMAS[nome or "botao2"]
	x, y, w = floor(x + 0.5), floor(y + 0.5), floor(w + 0.5) -- sem fresta entre os três pedaços
	local e = min(16, w / 2)
	local x1, x2, y1, y2 = q[1] + 0.5, q[1] + q[3] - 0.5, q[2] + 0.5, q[2] + q[4] - 0.5
	sprite("arte", x1, y1, x1 + 16, y2, x, y, e, h, c or COR.branco, a)
	sprite("arte", x1 + 16, y1, x2 - 16, y2, x + e, y, w - 2 * e, h, c or COR.branco, a)
	sprite("arte", x2 - 16, y1, x2, y2, x + w - e, y, e, h, c or COR.branco, a)
end

function T.lado(x, w, c, a) sprite("lado", 1, 1, 1023, 63, x, 0, w, 1080, c, a) end -- fundo do painel, some para a direita
-- cartão da Grade: camisa e nome já desenhados, 20 por folha
function T.cartao(corte, n, x, y, w, h)
	local p = "grade_" .. corte .. "_" .. floor((n - 1) / 20) + 1
	n = (n - 1) % 20
	PAGINAS[p] = PAGINAS[p] or { p .. ".png", 1360, 1280 }
	local u, v = n % 5 * 272, floor(n / 5) * 320
	sprite(p, u + 1, v + 1, u + 271, v + 319, x, y, w, h, COR.branco)
end
-- foto grande, frente ou costas
function T.foto(corte, n, costas, x, y, l, a)
	local p = "peca_" .. corte .. "_" .. n
	PAGINAS[p] = PAGINAS[p] or { p .. ".png", 1536, 768 }
	local u = costas and 768 or 0
	sprite(p, u + 1, 1, u + 767, 767, x, y, l, l, COR.branco, a)
end

-- ---- texto -------------------------------------------------------------------------------------
-- texto -> lista de códigos (o Luau do jogo não tem a biblioteca utf8)
local function codigos(s)
	local o, i = {}, 1
	while i <= #s do
		local c, n = string.byte(s, i), 0
		if c >= 0xF0 then c, n = c - 0xF0, 3 elseif c >= 0xE0 then c, n = c - 0xE0, 2 elseif c >= 0xC0 then c, n = c - 0xC0, 1 end
		for k = 1, n do c = c * 64 + ((string.byte(s, i + k) or 0x80) - 0x80) end
		o[#o + 1] = c
		i = i + 1 + n
	end
	return o
end
T.codigos = codigos

function T.maiuscula(s) -- com acento
	return (string.gsub(string.upper(s), "\195([\160-\190])", function(c) return "\195" .. string.char(string.byte(c) - 32) end))
end
local function larguraDe(cs, f, ate)
	local w = 0
	for i = 1, ate or #cs do
		local g = f.g[cs[i]] or (cs[i] ~= 32 and f.g[63])
		w = w + (g and g[4] or f.espaco)
	end
	return w
end

local function corpoDe(tam) return tam > 38 and 76 or 34 end

function T.mede(s, tam)
	local corpo = corpoDe(tam)
	return larguraDe(codigos(s), A.LETRAS[corpo]) * tam / corpo
end

-- escreve com o topo da linha em y; al = "c" centro, "d" direita; larg corta com reticências. Devolve a largura.
function T.texto(s, x, y, tam, c, al, larg, a)
	if s == "" then return 0 end
	local corpo = corpoDe(tam)
	local f, k = A.LETRAS[corpo], tam / corpo
	local cs = codigos(s)
	local w = larguraDe(cs, f) * k
	if larg and w > larg then
		local n, fim = #cs, f.g[0x2026][4]
		while n > 1 and (larguraDe(cs, f, n) + fim) * k > larg do n = n - 1 end
		for i = #cs, n + 1, -1 do cs[i] = nil end
		cs[n + 1] = 0x2026
		w = larguraDe(cs, f) * k
	end
	local px = x - (al == "c" and w / 2 or al == "d" and w or 0)
	for i = 1, #cs do
		local q = f.g[cs[i]] or (cs[i] ~= 32 and f.g[63])
		if q then
			local s = corpo > 50 and 14 or 6 -- o acento das maiúsculas passa do topo da linha
			sprite("letras", q[1], q[2] - s, q[1] + q[3], q[2] + f.h, px - 3 * k, y - s * k, q[3] * k, (f.h + s) * k, c, a)
			px = px + q[4] * k
		else
			px = px + f.espaco * k
		end
	end
	return w
end

function T.dinheiro(n)
	local neg = n < 0
	local s = string.format("%d", floor(math.abs(n) + 0.5))
	local o = ""
	while #s > 3 do o = "." .. string.sub(s, -3) .. o s = string.sub(s, 1, -4) end
	return (neg and "- " or "") .. "US$ " .. s .. o
end

-- quebra em até n linhas; devolve quantas usou
function T.paragrafo(s, x, y, tam, c, larg, n, passo)
	local linha, feitas = "", 0
	for p in string.gmatch(s, "%S+") do
		local tenta = linha == "" and p or linha .. " " .. p
		if linha ~= "" and feitas < n - 1 and T.mede(tenta, tam) > larg then
			T.texto(linha, x, y + feitas * passo, tam, c)
			linha, feitas = p, feitas + 1
		else
			linha = tenta
		end
	end
	if linha ~= "" then T.texto(linha, x, y + feitas * passo, tam, c, "e", larg) feitas = feitas + 1 end
	return feitas
end

-- linha de teclas: { {tecla, texto}, ... } a partir de x; al = "c" centro, "d" termina em x
local function largTecla(t) return max(38, T.mede(t, 24) + 22) end
function T.largura(lista)
	local w = -34
	for _, l in ipairs(lista) do w = w + largTecla(l[1]) + 12 + T.mede(l[2], 26) + 34 end
	return w
end
function T.teclas(lista, x, y, al, cor, letra)
	if al then x = x - T.largura(lista) / (al == "c" and 2 or 1) end
	for _, l in ipairs(lista) do
		local w = largTecla(l[1])
		T.forma("tecla", x, y, w, 38, cor or COR.claro)
		T.texto(l[1], x + w / 2, y + 5, 24, letra or COR.tinta, "c")
		x = x + w + 12
		x = x + T.texto(l[2], x, y + 4, 26, cor or COR.claro) + 34
	end
	return x
end

-- mudaY: F vira o botão Y no VODKA; lida como tecla, não troca o modo presente sozinha
-- ---- entrada -----------------------------------------------------------------------------------
local VK = { esq = 0x41, dir = 0x44, cima = 0x57, baixo = 0x53, giraE = 0x4A, giraD = 0x4C, presente = 0x50, mudaY = 0x46, aba = 0x09, ok = 0x0D, voltar = 0x52, abre = 0x45, clique = 0x01 }
local PAD = { esq = "DPAD_LEFT", dir = "DPAD_RIGHT", cima = "DPAD_UP", baixo = "DPAD_DOWN", aba = "LB", presente = "Y", ok = "A", voltar = "B", abre = "RB" }
local REPETE = { esq = true, dir = true, cima = true, baixo = true }
local seguro, proxima, bateu, preso, cru, desdeTecla = {}, {}, {}, {}, {}, 99
T.controle = false -- true quando a última entrada foi de um controle de verdade

function T.le(dt)
	desdeTecla = desdeTecla + dt
	local algum, baixo = false, {}
	for n, vk in pairs(VK) do
		local ok, v = pcall(vise.input.is_key_down, vk)
		baixo[n] = ok and v == true
		if baixo[n] then algum = true end
	end
	for n in pairs(VK) do
		local down = baixo[n]
		bateu[n] = false
		seguro[n] = seguro[n] or 0
		-- o VODKA também transforma teclas em botões: logo depois de uma tecla o controle não conta
		if PAD[n] and not algum and desdeTecla > 0.35 then
			local okp, vp = pcall(vise.input.pad_is_down, PAD[n])
			if okp and vp == true then down = true T.controle = true end
		end
		cru[n] = down
		if preso[n] then -- já estava apertada quando a tela trocou (W ao entrar andando): só vale depois de soltar
			if down then down = false else preso[n] = nil end
		end
		if down then
			if seguro[n] == 0 then
				bateu[n] = true
				proxima[n] = 0.38
			elseif REPETE[n] and seguro[n] >= proxima[n] then
				bateu[n] = true
				proxima[n] = seguro[n] + 0.085
			end
			seguro[n] = seguro[n] + max(dt, 0.001)
		else
			seguro[n] = 0
		end
	end
	if algum then desdeTecla = 0 T.controle = false end
end
function T.apertou(n) return bateu[n] == true end
function T.engole() for n in pairs(bateu) do bateu[n] = false if (seguro[n] or 0) > 0 then preso[n] = true end end end

-- giro do personagem: J e L no teclado, analógico direito no controle
function T.olhar()
	if not T.controle then return ((seguro.giraD or 0) > 0 and 1 or 0) - ((seguro.giraE or 0) > 0 and 1 or 0) end
	local ok, v = pcall(vise.native.call, "PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, vise.joaat("INPUT_LOOK_LR"))
	return ok and type(v) == "number" and v == v and clamp(v, -1, 1) or 0
end

-- controles do jogo desligados enquanto uma tela está aberta (lista da ui_kit do VISE, licença MIT)
local TRAVA = {
	0x4CF871D0, 0x0F39B3D4, 0x972F8D1E, 0xE8342FF2, 0x580C4473, 0xF1301666, 0xAC4BD4F1, 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0x07CE1E61, 0xF84FA74F,
	0xB2F377E8, 0xE30CD707, 0xDE794E3E, 0xDB096B85, 0x06052D11, 0x7DCA9C75, 0xB73BCA77, 0xF19BE385, 0x9469BE68, 0xCEE12B50, 0xD0842EDF, 0xF78D7337,
	0x7F8D09B8, 0x9959A6F0, 0xF8982F00, 0xF63A17F9, 0x26A18F47, 0x09A92B8B, 0xF6BB7378, 0x424BD2D2, 0xFEFAB9B4, 0x63A0D258, 0x65D24C98, 0x22E0F7E7,
	0x9785CE13, 0x889A626F, 0x4D8FB4C1, 0xFDA83190,
}
-- a tela fechou, mas uma tecla dela ainda pode estar embaixo: na rua o R bate e o TAB puxa a arma. Vale a tecla de verdade,
-- porque depois de engole() o "seguro" já é zero
function T.soltou() return not (cru.voltar or cru.aba or cru.ok or cru.presente or cru.mudaY or cru.clique) end
local PAUSA = { "INPUT_FRONTEND_PAUSE", "INPUT_FRONTEND_PAUSE_ALTERNATE" }
function T.trava()
	for _, h in ipairs(TRAVA) do pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end -- true = também o que já está em curso; com false o jogo ainda ouvia
	for _, n in ipairs(PAUSA) do pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, vise.joaat(n), true) end
end

function T.medeTela()
	local ok, l, h = pcall(function()
		local bw, bh = buffer.create(8), buffer.create(8)
		vise.native.call("GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", bw, bh)
		return buffer.readi32(bw, 0), buffer.readi32(bh, 0)
	end)
	if ok and l >= 320 and h >= 200 and l <= 16384 and h <= 16384 then T.LT = 1080 * l / h end
end

function T.projeta(x, y, z)
	local ok, na, sx, sy = pcall(function()
		local bx, by = buffer.create(8), buffer.create(8)
		local v = vise.native.call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx, by)
		return v, buffer.readf32(bx, 0), buffer.readf32(by, 0)
	end)
	if ok and na == true then return sx * T.LT, sy * 1080 end
end

return T
