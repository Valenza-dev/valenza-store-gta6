-- Valenza Store: o painel (Grade): camisas à esquerda, personagem vestido à direita. Escolha do usuário em 25/12/2026.
-- desenha(c): c = { pecas, sel, topo, corte, abas, aba, ent, m, no, tem(p), p, vestindo, apagado, estado, acao, presente }
local T = require("valenza_tela")
local COR = T.COR
local GRAFITE, GRAFITE2 = { 0.15, 0.147, 0.158 }, { 0.3, 0.295, 0.31 }
local X, LARG, FIM = 70, 720, 830 -- começo e largura da grade; onde o fundo escuro começa a sumir

local M = { x = X, col = 5, lin = 4, teclas = "W A S D", avisoY = 900, desce = 0.02 }
-- onde fica o personagem: no meio do espaço livre; no presente ele vai para o canto e abre lugar para as fotos da camisa
function M.centro(presente) return presente and T.LT * 0.89 or (FIM + 60 + T.LT) / 2 end
function M.avisoX() return (FIM + 60 + T.LT) / 2 end
function M.fotos(presente) -- centro e tamanho das fotos grandes
	local k = math.min(1, (T.LT - FIM) / 1090)
	if presente then return FIM + 20 + 350 * k, 470, 0.62 * k end
	return M.avisoX(), 470, 0.78 * k
end
M.desenha = function(c, V)
	local dx = -60 * (1 - c.ent)
	T.lado(0, 1150 + dx, COR.preto, 0.93)
	local x = X + dx
	local lm = T.texto("VALENZA STORE", x, 28, 36, COR.ouro)
	if c.presente then T.texto("Presente " .. c.presente, x + lm + 24, 33, 30, COR.claro) end
	T.texto(T.maiuscula(c.p.nome), x - 2, 76, 68, COR.claro, "e", LARG)
	local ax = x
	if #c.abas > 1 then
		for n, nome in ipairs(c.abas) do -- cortes da Lucia lado a lado, o atual sublinhado
			local este = n == c.aba
			local w = T.texto(nome, ax, 164, 30, este and COR.claro or COR.cinza)
			if este then T.caixa(ax, 204, w, 3, COR.ouro) end
			ax = ax + w + 34
		end
	else T.texto(c.p.texto, x, 168, 26, COR.cinza, "e", LARG) end
	for n = 1, V.col * V.lin do
		local i = c.topo * V.col + n
		local p = c.pecas[i]
		if not p then break end
		local lx, ly, este = x + (n - 1) % V.col * 146, 222 + math.floor((n - 1) / V.col) * 170, i == c.sel
		T.forma("cartao", lx, ly, 136, 160, este and GRAFITE2 or GRAFITE, este and 1 or 0.92)
		if este then T.forma("brilho", lx + 4, ly + 4, 128, 128, p.cor, 0.5) end
		T.cartao(c.corte, i, lx, ly, 136, 160)
		if este then T.forma("aro", lx - 5, ly - 5, 146, 170, COR.claro) end
		if c.no == p.hash[c.corte] then T.forma("certo", lx + 112, ly + 6, 18, 18, COR.ouro)
		elseif c.tem(p) then T.forma("certo", lx + 112, ly + 6, 18, 18, COR.claro, 0.6) end
	end
	-- onde a grade está na lista toda
	local linhas = math.ceil(#c.pecas / V.col)
	if linhas > V.lin then
		T.caixa(x + 734, 222, 5, 670, GRAFITE2)
		T.caixa(x + 734, 222 + 670 * c.topo / linhas, 5, 670 * V.lin / linhas, COR.ouro)
	end
	-- preço, ação e posição
	local w = T.texto(c.estado, x, 912, 44, c.vestindo and COR.ouro or COR.claro)
	local lb = T.mede(c.acao, 36) + 56
	T.barra(x + w + 28, 908, lb, 58, c.apagado and GRAFITE2 or COR.claro)
	T.texto(c.acao, x + w + 28 + lb / 2, 917, 36, c.apagado and COR.claro or COR.tinta, "c")
	T.texto(c.sel .. " / " .. #c.pecas, x + LARG, 924, 26, COR.cinza, "d")
end
return M
