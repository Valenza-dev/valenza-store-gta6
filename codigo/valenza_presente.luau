-- Valenza Store: camisa de presente entre o Jason e a Lucia.
-- Quem compra paga na hora. A peça fica na fila e entra no guarda-roupa de quem ganhou quando o jogador passar a ser essa
-- pessoa, porque o jogo só abre o guarda-roupa de quem está sendo jogado.
local Loja = require("wardrobe_shop")
local G = {}
local min, floor = math.min, math.floor
local function call(nome, sig, ...) return pcall(vise.native.call, nome, sig, ...) end
local function log(s) vise.log("[valenza] " .. s) end
G.QUEM = {
	jason = { nome = "Jason", para = "para o Jason", ele = "Ele", outro = "lucia", chave = "j" },
	lucia = { nome = "Lucia", para = "para a Lucia", ele = "Ela", outro = "jason", chave = "l" },
}
local PONTOS = 2 -- carinho por presente, uma vez por dia do jogo

-- ---- fila guardada: "id,id" ------------------------------------------------------------------------
local fila = nil
local function le()
	if fila then return fila end
	fila = {}
	local ok, s = pcall(vise.storage.get, "presentes")
	if ok and type(s) == "string" then for id in string.gmatch(s, "[^,]+") do fila[#fila + 1] = id end end
	return fila
end
local function grava() return (pcall(vise.storage.set, "presentes", table.concat(le(), ","))) end
local function acha(id) for i, x in ipairs(le()) do if x == id then return i end end end
-- a loja só registra no jogo as peças do jogador, então "já é sua" vem também do que ficou guardado
function G.tem(id)
	if Loja.has_item(id) then return true end
	local ok, v = pcall(vise.storage.get, "owned:" .. id)
	return ok and v == true
end
function G.recebe(id, sim) return (pcall(vise.storage.set, "owned:" .. id, sim ~= false)) end
function G.pendente(id) return acha(id) ~= nil end

-- ---- pagamento: carteira e, se não der, o BuckMe, como nas compras do VISE ----------------------------
local CARTEIRA = 0x96F2DE61
local function paga(n)
	local ok, tem = call("VISE::_ADD_CASH", "u32,i64->i64", CARTEIRA, 0)
	if ok and type(tem) == "number" and tem >= n then
		local ok2, ficou = call("VISE::_ADD_CASH", "u32,i64->i64", CARTEIRA, -n)
		return ok2 and type(ficou) == "number" and ficou >= 0 and tem - ficou >= n
	end
	local okb, tirou = call("VISE::_BANK_DEBIT", "i64->i64", n)
	return okb and type(tirou) == "number" and tirou >= n
end

-- ---- carinho ---------------------------------------------------------------------------------------
local function relacao()
	local ok, v = call("PLAYER::_GET_RELATIONSHIP_VALUE", "->f32")
	return ok and type(v) == "number" and v == v and v >= 0 and v <= 100 and floor(v + 0.5) or nil
end
local function hoje()
	local oa, a = call("CLOCK::GET_CLOCK_YEAR", "->i32")
	local om, m = call("CLOCK::GET_CLOCK_MONTH", "->i32")
	local od, d = call("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
	return oa and om and od and string.format("%d-%d-%d", a, m, d) or nil
end
local function carinho(q)
	local dia = hoje()
	local ok, ultimo = pcall(vise.storage.get, "presente_dia")
	if dia and ok and ultimo == dia then return " Só um presente por dia aproxima vocês." end
	local antes = relacao()
	if not antes then log("relacionamento não lido") return "" end
	if antes >= 100 then log("presente para " .. q.nome .. ": relacionamento já em 100 de 100") return " O amor de vocês já está no máximo!" end
	call("PLAYER::_SET_RELATIONSHIP_VALUE", "i32,u32->", min(100, antes + PONTOS), 0)
	local depois = relacao()
	log(string.format("presente para %s: relacionamento de %d para %s", q.nome, antes, tostring(depois)))
	if dia then pcall(vise.storage.set, "presente_dia", dia) end
	return depois and depois > antes and " O relacionamento de vocês melhorou." or ""
end

-- ---- mensagens no celular ----------------------------------------------------------------------------
local FALAS = {
	lucia = { "Me contaram que você passou no Valenza. %s? Você me conhece mesmo.", "%s, Jason? Vou usar hoje. Te amo.", "Adorei a %s. Agora falta uma igual para você." },
	jason = { "%s? Valeu, Lu. Essa eu não tiro mais.", "Você lembrou de mim no Valenza. A %s é demais.", "Lucia... %s. Não precisava. Mas que bom que comprou." },
}
local recados = {}
local function texto(s) local b = buffer.create(#s + 1) buffer.writestring(b, 0, s) return b end
-- A conversa fica no celular: um contato por pessoa, com as últimas mensagens. O VISE apaga contatos e conversas ao fechar o
-- jogo, então elas são guardadas aqui e escritas de novo. Quem está sendo jogado não aparece como contato dele mesmo.
local GUARDA, conversa, contato, tentaCel = 6, nil, {}, 0
local function historico()
	if conversa then return conversa end
	conversa = { jason = {}, lucia = {} }
	local ok, s = pcall(vise.storage.get, "conversa")
	if ok and type(s) == "string" then
		for de, fala in string.gmatch(s, "(%a+)|([^\n]+)") do if conversa[de] then table.insert(conversa[de], fala) end end
	end
	return conversa
end
local function anota(de, s)
	local h = historico()
	table.insert(h[de], (string.gsub(s, "\n", " ")))
	while #h[de] > GUARDA do table.remove(h[de], 1) end
	local l = {}
	for _, d in ipairs({ "jason", "lucia" }) do for _, f in ipairs(h[d]) do l[#l + 1] = d .. "|" .. f end end
	pcall(vise.storage.set, "conversa", table.concat(l, "\n"))
end
local function sms(id, s)
	local ok, r = call("VISE::_SMS_SEND", "u32,buf,i32,u32->u32", id, texto(s), 0, 0)
	return ok and type(r) == "number" and r ~= 0, r
end
local function celular() local g = vise.gameui return type(g) == "table" and type(g.phone) == "table" and g.phone or nil end
local function tiraContato(de)
	local f = celular()
	call("VISE::_SMS_CLEAR_THREAD", "u32->b", contato[de])
	if f and type(f.contact_remove) == "function" then pcall(f.contact_remove, contato[de]) end
	contato[de] = nil
end
local function contatos(eu)
	local f = celular()
	if not f or type(f.contact_add) ~= "function" then return end
	for _, de in ipairs({ "jason", "lucia" }) do
		local quer = eu ~= nil and eu ~= de and #historico()[de] > 0
		if contato[de] and not quer then tiraContato(de) end
		if quer and not contato[de] then
			local ok, id, e = pcall(f.contact_add, G.QUEM[de].nome, "Presentes do Valenza", nil, nil, true)
			if ok and type(id) == "number" and id > 0 then
				contato[de] = id
				local foi = 0
				for _, s in ipairs(historico()[de]) do if sms(id, s) then foi = foi + 1 end end
				log("conversa com " .. G.QUEM[de].nome .. " no celular: " .. foi .. " mensagem(ns)")
			elseif not G.avisou then G.avisou = true log("contato no celular recusado: " .. tostring(ok and e or id)) end
		end
	end
end
function G.fim() for _, de in ipairs({ "jason", "lucia" }) do if contato[de] then tiraContato(de) end end end
local function mensagem(de, s, eu)
	local q = G.QUEM[de]
	local tinha = contato[de]
	anota(de, s)
	if tinha then sms(tinha, s) else contatos(eu) end
	local ok, id = call("VISE::_PHONE_NOTIFY", "u32,buf,buf,buf,u32,u64,u32->u32", contato[de] or vise.joaat("valenza_" .. q.chave), texto(q.nome), texto(q.nome), texto(s), 1, 0, 9000)
	log("mensagem de " .. q.nome .. (ok and type(id) == "number" and id ~= 0 and " no celular" or " não saiu: " .. tostring(id)))
end

-- compra para quem está jogando; devolve certo, recado
function G.compraMinha(id, preco)
	if not G.recebe(id) then return false, "Não deu para guardar a compra agora." end
	if not paga(preco) then G.recebe(id, false) return false, "Dinheiro insuficiente." end
	log("comprada: " .. id)
	return true
end

-- compra a peça id para a pessoa; devolve certo, recado
function G.compra(id, nome, para, preco)
	local q = G.QUEM[para]
	if G.tem(id) or acha(id) then return false, q.ele .. " já tem essa camisa." end
	local l = le()
	l[#l + 1] = id
	if not grava() then l[#l] = nil return false, "Não deu para guardar o presente agora." end
	if not paga(preco) then table.remove(l, acha(id)) grava() return false, "Dinheiro insuficiente." end
	log("presente comprado: " .. id)
	local f = FALAS[para]
	recados[#recados + 1] = { de = para, s = string.gsub(f[#nome % #f + 1], "%%s", nome), t = 8 }
	return true, "Presente comprado! " .. q.ele .. " vai adorar." .. carinho(q)
end

-- todo quadro: mensagens com atraso e entrega a quem está sendo jogado agora
local era, calmo, tentaEm = nil, 0, 0
function G.passa(dt, eu, nomeDe, livre)
	local r = recados[1]
	if r then
		r.t = r.t - dt
		if r.t <= 0 then table.remove(recados, 1) if r.de ~= eu then mensagem(r.de, r.s, eu) end end
	end
	if eu ~= era then era, calmo = eu, 0 end
	calmo, tentaEm, tentaCel = calmo + dt, tentaEm - dt, tentaCel - dt
	if eu and tentaCel <= 0 and calmo > 1 then tentaCel = 3 contatos(eu) end
	if not eu or not livre or calmo < 5 or tentaEm > 0 or #le() == 0 then return end
	tentaEm = 3
	local chegou = {}
	for i = #fila, 1, -1 do
		local nome, dono = nomeDe(fila[i])
		if dono == eu then
			if G.recebe(fila[i]) then -- a loja põe no guarda-roupa do jogo em seguida
				log("presente entregue: " .. fila[i])
				chegou[#chegou + 1] = nome
				table.remove(fila, i)
			else log("presente esperando: " .. fila[i]) tentaEm = 20 end
		end
	end
	if #chegou > 0 then
		grava()
		mensagem(G.QUEM[eu].outro, "Deixei um presente no seu guarda-roupa: " .. table.concat(chegou, ", ") .. ". Espero que goste.", eu)
	end
end
return G
