-- Valenza Store: vestir e tirar as peças do mesmo jeito que a loja do jogo faz.
-- 1. Só saem as peças de cima, pela lista de valenza_pecas (shorts, tênis e o resto ficam). A função do jogo que acha
--    conflitos NÃO pode ser usada daqui: ela espera uma lista do script do jogo e, com outra coisa, derruba o jogo.
-- 2. A roupa montada é aplicada no corpo e gravada na roupa guardada do personagem, senão o jogo refaz sem a camisa.
-- 3. Na camisa larga da Lucia, shorts e calças com cinto furam o tecido: com eles entra o corte por dentro da cintura.
-- 4. Vigia: se a camisa some só porque a parte de baixo foi trocada, ela volta sozinha. Trocou a camisa, fica a escolhida.
local Pecas = require("valenza_pecas")
local R = {}
local N = vise.native
local min = math.min

local BASE, PORDENTRO = 0x44E21C90, 0x4052167A
local CINTO = {}
for _, k in ipairs({
	0x12218DA4, 0x1274965A, 0x1832A35D, 0x1B12EA0B, 0x1D9E4458, 0x223335D7, 0x244EF817, 0x2FD468C4, 0x31656AEC, 0x31C01761,
	0x3586BD24, 0x36E85F41, 0x378FA304, 0x3D35A9E8, 0x3D3B8117, 0x3F5507C1, 0x40B40BE3, 0x4244B86A, 0x44ADFACC, 0x49B004D4,
	0x4C864CED, 0x4D784A6D, 0x4EF8A86C, 0x53AD3617, 0x55D75570, 0x58D9612F, 0x5A6ACBE2, 0x5EB87151, 0x6118E2FA, 0x6AB504EA,
	0x7C1E190C, 0x7D68054E, 0x82E6EF31, 0x85DF3B3E, 0x8A9335F6, 0x8C4CB965, 0x95AEDF41, 0x97D1D073, 0x981DDFBB, 0x9BDB4234,
	0xA160F241, 0xA1A82B27, 0xAE54E727, 0xB3AA96D4, 0xB66551D9, 0xC2CD0EB3, 0xC32C10D5, 0xC3E51587, 0xC3F9BBD6, 0xCFCE184C,
	0xD7E4213A, 0xD7F92168, 0xD88C531C, 0xE4F45301, 0xE7D8DA2E, 0xED590E98, 0xEDA64CBE, 0xEDBB4CEC, 0xEDBD3931, 0xEECF8B97,
	0xEF4EACBB, 0xF8E57C47, 0xF9036ACF, 0xFBFEE65E,
}) do CINTO[k] = true end
-- roupas guardadas que o jogo não deixa mexer (missão, banho...): nelas nada é gravado
local FECHADAS = { [0x2750D0B2] = true, [0x5F255430] = true, [0xA714BF1A] = true, [0xE2C176D8] = true }

local minhas = {} -- ficha -> { hash, corte, quem }
function R.peca(hash, corte, quem) minhas[hash] = { hash = hash, corte = corte, quem = quem } end

local function log(s) vise.log("[valenza] " .. s) end
-- se uma função do jogo quebrar por dentro, nada mais é chamado até reiniciar: insistir derruba o jogo
R.quebrou = false
local function call(nome, sig, ...)
	if R.quebrou then return false, "desligado" end
	local ok, a, b, c = pcall(N.call, nome, sig, ...)
	if not ok and string.find(tostring(a), "internal", 1, true) then
		R.quebrou = true
		log("a função " .. nome .. " quebrou no jogo; troca de roupa desligada até reiniciar")
	end
	return ok, a, b, c
end
local function hex(k) return string.format("0x%08X", k) end
local function par(variante, ficha) return string.format("0x%08X%08X", variante, ficha) end

-- ---- coleções: a lista de peças de uma roupa --------------------------------------------------------
local function solta(c) if c then call("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", c) end end
local function copia(ped, base)
	local ok, c = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->u32")
	if not ok or type(c) ~= "number" or c % 65536 == 65535 then return nil end
	local ok1, a = call(base and "MISC::_COPY_PED_BASE_OUTFIT_TO_COLLECTION" or "MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,u32->b", ped, c)
	if not ok1 or a ~= true then solta(c) return nil end
	return c
end
local function lista(c)
	local o, por = {}, {}
	for i = 0, 95 do
		local ok, v = call("VISE::_GET_OUTFIT_COLLECTION_ITEM", "u32,i32->u64", c, i)
		if not ok or v == nil then break end
		local s = type(v) == "string" and string.match(v, "%x+$") or type(v) == "number" and string.format("%016X", v) or ""
		if type(v) == "string" and string.sub(v, 1, 2) == "0x" then s = string.sub(v, 3) end
		s = string.rep("0", 16 - #s) .. s
		local variante, ficha = tonumber(string.sub(s, 1, 8), 16), tonumber(string.sub(s, 9, 16), 16)
		if ficha == nil or ficha == 0 then break end
		o[#o + 1] = { v = variante, k = ficha }
		por[ficha] = variante
	end
	return o, por
end
local function comCinto(l)
	for _, i in ipairs(l) do if CINTO[i.k] then return true end end
	return false
end
local function varianteDe(p, l) return p.corte == "lucia" and comCinto(l) and PORDENTRO or BASE end
-- peças de cima de uma lista, sem contar as nossas
local function cimaDe(l)
	local o = {}
	for _, i in ipairs(l) do if Pecas.CIMA[i.k] and not minhas[i.k] then o[#o + 1] = i end end
	return o
end
local function inteira(l)
	for _, i in ipairs(l) do if Pecas.INTEIRA[i.k] then return true end end
	return false
end
local function limpaCima(c, l) -- deixa a coleção sem peça de cima
	for _, i in ipairs(l) do
		if minhas[i.k] or Pecas.CIMA[i.k] then call("MISC::_REMOVE_OUTFIT_COLLECTION_ITEM", "u32,u32->b", c, i.k) end
	end
end
local function poe(c, v, k)
	local ok, b = call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", c, par(v, k))
	return ok and b == true
end
R.INTEIRA = "peça inteiriça"

-- ---- guarda-roupa: marca de "vestido" dos itens -------------------------------------------------------
local function guid(hash) -- o mesmo que o VISE dá a cada item que ele põe no guarda-roupa
	local g = buffer.create(32)
	buffer.writeu32(g, 0, 0x80000000)
	buffer.writeu32(g, 8, 0x56495345)
	buffer.writeu32(g, 12, hash)
	return g
end
local function fichaDe(hash)
	local info = buffer.create(128)
	local ok, cheio = call("ITEMDATABASE::ITEMDATABASE_FILLOUT_ITEM_INFO", "u32,buf->b", hash, info)
	local k = ok and cheio == true and buffer.readu32(info, 0x18) or 0
	return k ~= 0 and k or hash
end
-- entra(ficha, hash) diz true = vestir, false = tirar, nil = não mexer; nosso = um item da loja já guardado
local function marca(ped, nosso, decide)
	local ok, inv = call("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	if not ok or type(inv) ~= "number" or inv == 0 or inv == -1 then return false end
	local eu = buffer.create(128)
	local ok1, tem = call("INVENTORY::INVENTORY_GET_INVENTORY_ITEM", "i32,buf,buf,b->b", inv, guid(nosso), eu, false)
	if not ok1 or tem ~= true then return false end
	local slot = buffer.readu32(eu, 0x24)
	local pai, casa = buffer.create(32), buffer.create(128)
	buffer.copy(pai, 0, eu, 0x14, 16)
	local ok2, tem2 = call("INVENTORY::INVENTORY_GET_INVENTORY_ITEM", "i32,buf,buf,b->b", inv, pai, casa, false)
	if not ok2 or tem2 ~= true or slot == 0 then return false end
	local tira, poe = {}, {}
	for i = 0, min(buffer.readu32(casa, 0x38), 8192) - 1 do
		local f = buffer.create(128)
		local ok3, tem3 = call("INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD", "i32,buf,i32,buf->b", inv, pai, i, f)
		if ok3 and tem3 == true and buffer.readu32(f, 0x24) == slot then
			local hash, vestida = buffer.readu32(f, 0x10), buffer.readu8(f, 0x28) ~= 0
			local quer = decide(hash, vestida)
			if quer == true and not vestida then poe[#poe + 1] = f elseif quer == false and vestida then tira[#tira + 1] = f end
		end
	end
	for _, f in ipairs(tira) do call("INVENTORY::_INVENTORY_EQUIP_ITEM_WITH_GUID", "i32,buf,b,u32->i32", inv, f, false, 0) end
	for _, f in ipairs(poe) do call("INVENTORY::_INVENTORY_EQUIP_ITEM_WITH_GUID", "i32,buf,b,u32->i32", inv, f, true, 0) end
	return true
end

-- ---- o trabalho de vestir, um pedaço por quadro ---------------------------------------------------------
local obra = nil
function R.ocupado() return obra ~= nil and not obra.previa and obra.fase ~= "volta" end -- a prévia pode ser interrompida
function R.vestindo() return R.ocupado() and obra.fase ~= "grava" end
function R.larga() if obra then solta(obra.c) obra = nil end end
local ruins = {} -- peças cuja prévia falhou: não insiste
local function falha(motivo)
	log("roupa: " .. motivo)
	if obra and obra.previa then ruins[obra.p.hash] = true end
	local f = obra and obra.fim
	R.larga()
	if f then f(false, motivo) end
end

local function guardados(quem)
	local o, t = {}, vise.storage.get("antes2_" .. quem)
	if type(t) == "string" then for p in string.gmatch(t, "0x(%x+)") do if #p == 16 then o[#o + 1] = { v = tonumber(string.sub(p, 1, 8), 16), k = tonumber(string.sub(p, 9), 16) } end end end
	return o
end
local function charDe()
	local ok, h = call("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
	return ok and type(h) == "number" and h ~= 0 and h or nil
end

-- ---- prévia no corpo ------------------------------------------------------------------------------------
-- Enquanto a loja está aberta, a roupa de verdade fica guardada em orig; a prévia só troca o que aparece.
local orig = nil -- { ped, c, l, nossa, v, pronta }; mostra = hash em prévia
local mostra = nil
local function daColecao(c)
	local l = lista(c)
	local nossa, v
	for _, i in ipairs(l) do if minhas[i.k] then nossa, v = minhas[i.k], i.v end end
	return l, nossa, v
end
local function largaOrig()
	if orig then solta(orig.c) end
	orig, mostra = nil, nil
end
function R.guarda(ped) -- fotografa a roupa atual, para voltar depois da prévia
	largaOrig()
	local c = copia(ped)
	if not c then return false end
	local l, nossa, v = daColecao(c)
	if #l == 0 then solta(c) return false end
	orig = { ped = ped, c = c, l = l, nossa = nossa, v = v }
	local ok, foi = call("VISE::_LOAD_OUTFIT_COLLECTION", "u32->b", c) -- deixa carregada: a volta é na hora
	orig.pronta = ok and foi == true
	return true
end
local function aplicaRoupa(ped, c) -- true = aplicada; false = ainda carregando
	local ok, req = call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "u32->h", c)
	if not ok or req == nil or req == 0 then return false end
	local okl, pronto = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", req)
	if not okl or pronto ~= true then return false end
	return (call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", ped, req, false))
end
function R.mostrando() return mostra end
function R.podePrevia() return orig ~= nil and not R.quebrou and not inteira(orig.l) end
function R.previa(ped, hash) -- mostra a peça no corpo sem comprar nem guardar nada
	local p = minhas[hash]
	if obra or not p or not orig or orig.ped ~= ped or mostra == hash or ruins[hash] or inteira(orig.l) then return end
	if orig.nossa and orig.nossa.hash == hash then
		if mostra == nil then mostra = hash return end
		obra = { ped = ped, t = 0, fase = "volta", mostra = hash }
	else
		obra = { ped = ped, p = p, t = 0, fase = "monta", previa = true }
	end
end
function R.falhou(hash) return ruins[hash] == true end
function R.perdoa(hash) ruins[hash] = nil end
function R.tiraPrevia(ped) -- volta a roupa de verdade sem sair do provador
	if not orig or orig.ped ~= ped or obra and not obra.previa then return end
	R.larga()
	if mostra ~= nil and not (orig.nossa and orig.nossa.hash == mostra) then obra = { ped = ped, t = 0, fase = "volta" } end
end
function R.fechaPrevia(ped) -- devolve a roupa de verdade
	if not orig then return end
	if obra and not obra.previa and obra.fase ~= "volta" then orig.sai = true return end -- compra em andamento: solta no fim
	R.larga()
	local mudou = mostra ~= nil and not (orig.nossa and orig.nossa.hash == mostra)
	if not mudou or orig.ped ~= ped then largaOrig() return end
	obra = { ped = ped, t = 0, fase = "volta", sai = true }
end
function R.desfazJa() -- mod sendo recarregado: não há próximo quadro
	if orig and mostra and orig.pronta and N.handle_valid(orig.ped) == true then aplicaRoupa(orig.ped, orig.c) end
	R.larga()
	largaOrig()
end

-- por que a peça não pode ser vestida agora (nil = pode)
function R.impede(ped)
	if R.quebrou then return "desligado" end
	if orig and orig.ped == ped then return inteira(orig.l) and R.INTEIRA or nil end
	local c = copia(ped)
	if not c then return "o jogo não copiou a roupa" end
	local l = lista(c)
	solta(c)
	return inteira(l) and R.INTEIRA or nil
end

-- veste a peça; fim(ok, motivo) é chamado quando a camisa está no corpo. guarda = lembrar da camisa que estava antes
-- provisoria = só no corpo: não mexe no guarda-roupa nem na roupa guardada
function R.veste(ped, hash, guarda, fim, provisoria)
	local p = minhas[hash]
	if not p then return false, "peça desconhecida" end
	R.larga()
	local l, tinha
	if orig and orig.ped == ped then
		l, tinha = orig.l, orig.nossa -- no corpo pode estar uma prévia: vale a roupa de verdade
	else
		local c = copia(ped)
		if not c then return false, "o jogo não copiou a roupa" end
		l, tinha = daColecao(c)
		solta(c)
	end
	if inteira(l) then return false, R.INTEIRA end
	local fora, txt = {}, {}
	for _, i in ipairs(cimaDe(l)) do fora[i.k] = true txt[#txt + 1] = par(i.v, i.k) end
	if guarda and (#txt > 0 or not tinha) then vise.storage.set("antes2_" .. p.quem, table.concat(txt, ",")) end
	log(string.format("vestir %s (%s): %d peças no corpo, saem: %s", hex(hash), p.corte, #l, #txt > 0 and table.concat(txt, " ") or "nenhuma"))
	if not provisoria then marca(ped, hash, function(h, vestida)
		if h == hash then return true end
		if vestida and (minhas[h] or fora[h] or fora[fichaDe(h)]) then return false end
		return nil
	end) end
	obra = { ped = ped, p = p, t = 0, fase = "monta", fim = fim, provisoria = provisoria }
	return true
end

-- tira a nossa e devolve a que estava antes; modelo = camiseta do jogo usada quando não há outra
function R.tira(ped, hash, modelo, fim)
	local p = minhas[hash]
	if not p then return false, "peça desconhecida" end
	R.larga()
	local volta = guardados(p.quem)
	if #volta == 0 and vise.storage.get("antes2_" .. p.quem) ~= "" then -- vazio de propósito = estava sem camisa
		local velho = vise.storage.get("antes_" .. p.quem) -- lembrança da primeira versão da loja
		volta = { { v = BASE, k = type(velho) == "number" and fichaDe(velho) or modelo } }
	end
	local quais = {}
	for _, i in ipairs(volta) do quais[i.k] = true end
	marca(ped, hash, function(h, vestida)
		if minhas[h] then return false end
		if not vestida and (quais[h] or quais[fichaDe(h)]) then return true end
		return nil
	end)
	log("tirar " .. hex(hash) .. ", volta " .. (volta[1] and par(volta[1].v, volta[1].k) or "sem camisa"))
	obra = { ped = ped, p = p, volta = volta, t = 0, fase = "monta", fim = fim }
	return true
end

-- a peça entrou no guarda-roupa depois de já estar no corpo: marca ela como a vestida
function R.marcaVestida(ped, hash)
	local p = minhas[hash]
	if not p then return end
	local fora = {}
	for _, i in ipairs(guardados(p.quem)) do fora[i.k] = true end
	marca(ped, hash, function(h, vestida)
		if h == hash then return true end
		if vestida and (minhas[h] or fora[h] or fora[fichaDe(h)]) then return false end
		return nil
	end)
end

local function grava(j) -- deixa a roupa nova como a roupa guardada do personagem
	local ch = charDe()
	if not ch then return end
	local ok, ativa = call("PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,i32->u32", ch, 0)
	if not ok or type(ativa) ~= "number" then log("roupa guardada: " .. tostring(ativa)) return end
	if ativa == 0 then ativa = j.ativa or 0 end
	if ativa == 0 or FECHADAS[ativa] then log("roupa guardada: nada a gravar em " .. hex(ativa)) return end
	local c = copia(j.ped, true)
	if not c then log("roupa guardada: o jogo não copiou a roupa") return end
	local l, por = lista(c)
	if j.volta then
		if j.p and por[j.p.hash] then
			limpaCima(c, l)
			for _, i in ipairs(j.volta) do poe(c, i.v, i.k) end
		end
	elseif por[j.p.hash] == nil then
		limpaCima(c, l)
		poe(c, varianteDe(j.p, l), j.p.hash)
	end
	local ok2, r = call("MISC::_COPY_OUTFIT_COLLECTION_TO_PERSCHAR_OUTFIT", "u32,u32,u32->b", ch, c, ativa)
	log(string.format("roupa guardada em %s: %s (%d peças)", hex(ativa), tostring(r), #l))
	solta(c)
	if ok2 and r == true then
		local ok3, agora = call("PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,i32->u32", ch, 0)
		if ok3 and agora ~= ativa then call("PERSCHAR::_SET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,u32,i32->", ch, ativa, 0) end
	end
end

function R.passa(dt)
	local j = obra
	if not j then
		if orig and orig.sai then R.fechaPrevia(orig.ped) end -- a loja fechou no meio de uma compra
		return
	end
	j.t = j.t + dt
	if R.quebrou then falha("desligado") return end
	if j.fase == "monta" then
		if j.t < 0.05 then return end
		local c = copia(j.ped)
		if not c then falha("o jogo não copiou a roupa") return end
		j.c = c
		local l = lista(c)
		limpaCima(c, l)
		local ok = true
		if j.volta then
			for _, i in ipairs(j.volta) do ok = ok and poe(c, i.v, i.k) end
		else
			ok = poe(c, varianteDe(j.p, l), j.p.hash)
		end
		local ok3, d = call("VISE::_LOAD_OUTFIT_COLLECTION", "u32->b", c)
		if not (ok and ok3 and d == true) then falha("o jogo não aceitou a peça: " .. tostring(ok) .. " " .. tostring(d)) return end
		if not j.previa then
			local ch = charDe()
			local ok4, ativa = call("PERSCHAR::_GET_ACTIVE_PERSCHAR_OUTFIT_HASH", "u32,i32->u32", ch or 0, 0)
			j.ativa = ok4 and type(ativa) == "number" and ativa or 0
		end
		j.fase, j.t = "carrega", 0
	elseif j.fase == "volta" then -- a roupa de verdade de novo
		if not orig then obra = nil return end
		if aplicaRoupa(j.ped, orig.c) or j.t > 4 then
			obra, mostra = nil, j.mostra
			if j.sai then largaOrig() end
		end
	elseif j.fase == "carrega" then
		if aplicaRoupa(j.ped, j.c) then
			if j.previa then
				solta(j.c)
				obra, mostra = nil, j.p.hash
				return
			end
			local ch = charDe()
			if ch then call("PERSCHAR::_SET_PERSCHAR_OUTFIT", "u32,u32->", ch, 0) end
			call("PED::_SET_PRESET_OUTFIT_FOR_PED", "h,u32->b", j.ped, 0)
			solta(j.c)
			j.c, j.fase, j.t = nil, "grava", 0
			if orig then
				if orig.sai then largaOrig() else R.guarda(j.ped) mostra = nil end
			end
			if j.fim then j.fim(true) j.fim = nil end
			return
		end
		if j.t > 6 then falha("a peça não terminou de carregar") end
	elseif j.t > 0.3 then
		local ok, e = true, nil
		if not j.provisoria then ok, e = pcall(grava, j) end
		if not ok then log("roupa guardada: erro " .. tostring(e)) end
		obra = nil
	end
end

-- ---- o que está no corpo ----------------------------------------------------------------------------------
local function le(ped)
	local c = copia(ped)
	if not c then return nil end
	local l, nossa, v = daColecao(c)
	solta(c)
	return { l = l, nossa = nossa, v = v }
end
function R.vestida(ped) -- hash da peça da loja que está no corpo
	if orig and orig.ped == ped then return orig.nossa and orig.nossa.hash or nil end -- a prévia não conta
	local e = le(ped)
	return e and e.nossa and e.nossa.hash or nil
end

-- ---- vigia -------------------------------------------------------------------------------------------------
local visto, espera, quando, tentou, vezes = nil, nil, 0, nil, 0
function R.esquece() visto, espera = nil, nil end
local function assinatura(l)
	local o = {}
	for _, i in ipairs(l) do if not minhas[i.k] then o[#o + 1] = i.k end end
	table.sort(o)
	for n, k in ipairs(o) do o[n] = hex(k) end
	return table.concat(o, " ")
end
local function refaz(ped, hash, ass, por)
	if tentou ~= ass then tentou, vezes = ass, 0 end
	if vezes >= 3 then return end
	vezes = vezes + 1
	log("vigia: " .. por .. ", tentativa " .. vezes)
	R.veste(ped, hash, false)
end
function R.vigia(ped, quem, t)
	if obra or orig or R.quebrou or t < quando then return end
	quando = t + 0.8
	local ok, livre = call("PLAYER::IS_PLAYER_CONTROL_ON", "i32->b", 0)
	if ok and livre == false then return end -- provador, loja ou cena: decide quando o jogador voltar a andar
	local e = le(ped)
	if not e or #e.l == 0 then return end
	local ass = assinatura(e.l)
	if e.nossa then
		espera = nil
		local quer = varianteDe(e.nossa, e.l)
		if e.nossa.corte == "lucia" and e.v ~= quer and not (visto and visto.ajustada == ass) then
			visto = { p = e.nossa, l = e.l, ajustada = ass }
			refaz(ped, e.nossa.hash, ass, quer == BASE and "camisa para fora da cintura" or "short com cinto, camisa por dentro")
			return
		end
		visto = { p = e.nossa, l = e.l, ajustada = visto and visto.ajustada }
		return
	end
	if not visto or visto.p.quem ~= quem then visto = nil return end
	-- a camisa saiu: foi troca de camisa ou só da parte de baixo?
	local tops = cimaDe(e.l)
	local topo, antes, agora = {}, {}, {}
	local velhas, conhecidas = {}, true
	for _, i in ipairs(guardados(quem)) do velhas[i.k] = true end
	for _, i in ipairs(tops) do topo[i.k] = true if not velhas[i.k] then conhecidas = false end end
	for _, i in ipairs(visto.l) do if not minhas[i.k] then antes[i.k] = true end end
	local sairam, entraram = 0, 0
	for _, i in ipairs(e.l) do if not topo[i.k] then agora[i.k] = true if not antes[i.k] then entraram = entraram + 1 end end end
	for k in pairs(antes) do if not agora[k] then sairam = sairam + 1 end end
	if inteira(e.l) or not conhecidas or sairam + entraram == 0 or sairam > 1 or entraram > 1 then
		log(string.format("vigia: camisa trocada pelo jogador (%d saíram, %d entraram)", sairam, entraram))
		visto, espera = nil, nil
		return
	end
	if espera ~= ass then espera = ass return end -- só age quando a roupa parou de mudar
	espera = nil
	refaz(ped, visto.p.hash, ass, "a camisa sumiu com a troca da parte de baixo")
end

return R
