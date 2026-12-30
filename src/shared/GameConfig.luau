-- GameConfig.luau
local GameConfig = {}

GameConfig.CELL = 2
GameConfig.START_MONEY = 40
GameConfig.MAX_BUILD_Y = 12
GameConfig.ROAD_LEN = 264
GameConfig.SALARY_TICK = 45

-- lotes (lado norte da rua)
GameConfig.PLOT_W = 16
GameConfig.PLOT_GAP = 2
GameConfig.PLOT_Z = 8
GameConfig.PLOT_COUNT = 6
GameConfig.PLOT_BASE_PRICE = 550
GameConfig.PLOT_STEP_PRICE = 150

function GameConfig.plot_price(px)
	return GameConfig.PLOT_BASE_PRICE + (px - 1) * GameConfig.PLOT_STEP_PRICE
end

function GameConfig.plot_cell_origin(px)
	return (px - 1) * (GameConfig.PLOT_W + GameConfig.PLOT_GAP) + 1, GameConfig.PLOT_Z
end

function GameConfig.plot_of_cell(cx, cz)
	if cz < GameConfig.PLOT_Z or cz > GameConfig.PLOT_Z + GameConfig.PLOT_W - 1 then
		return nil
	end
	local step = GameConfig.PLOT_W + GameConfig.PLOT_GAP
	local idx = math.floor((cx - 1) / step) + 1
	local rem = (cx - 1) % step
	if rem >= GameConfig.PLOT_W then return nil end
	if idx < 1 or idx > GameConfig.PLOT_COUNT then return nil end
	return idx
end

-- empregos: unlock = reputacao minima do casal
GameConfig.Jobs = {
	{
		id = "fruit", name = "Vendinha de Frutas", mode = "find",
		payMin = 8, payMax = 14, items = 5, rep = 4, unlock = 0,
		words = { "Manga", "Banana", "Uva", "Goiaba", "Pitanga", "Caju" },
		desc = "Venda frutas na barraquinha da esquina.",
	},
	{
		id = "market", name = "Supermercado", mode = "timing",
		payMin = 18, payMax = 30, items = 4, rep = 10, unlock = 30,
		desc = "Passe as compras no caixa sem errar o tempo.",
	},
	{
		id = "delivery", name = "Entregas de Bike", mode = "find",
		payMin = 40, payMax = 62, items = 4, rep = 18, unlock = 110,
		words = { "Pacote", "Caixa", "Sacola", "Envelope", "Marmita", "Malote" },
		desc = "Entregue o pacote no endereco certo.",
	},
	{
		id = "cleaning", name = "Faxina de Escritorio", mode = "timing",
		payMin = 70, payMax = 108, items = 5, rep = 28, unlock = 260,
		desc = "Limpe cada sala no ritmo certo.",
	},
	{
		id = "cook", name = "Cozinha do Bairro", mode = "timing",
		payMin = 120, payMax = 180, items = 5, rep = 42, unlock = 520,
		desc = "Prepare os pedidos na hora certa.",
	},
	{
		id = "driver", name = "Motorista de App", mode = "find",
		payMin = 190, payMax = 280, items = 4, rep = 60, unlock = 860,
		words = { "Centro", "Rodoviaria", "Shopping", "Hospital", "Fabrica", "Escola" },
		desc = "Ache o destino do passageiro.",
	},
	{
		id = "realtor", name = "Corretor de Terrenos", mode = "timing",
		payMin = 300, payMax = 430, items = 5, rep = 85, unlock = 1300,
		desc = "Feche o negocio no tempo do cliente.",
	},
}

function GameConfig.job_by_id(id)
	for _, job in ipairs(GameConfig.Jobs) do
		if job.id == id then return job end
	end
	return nil
end

-- moveis: boxes = { dx, dy, dz, w, h, d, bloco } em celulas a partir da celula clicada
GameConfig.Furniture = {
	{ id = "bed", name = "Cama", cost = 140, boxes = {
		{ 0, 0, 0, 2, 1, 4, "d" }, { 0, 1, 0, 2, 1, 1, "a" }, { 0, 1, 1, 2, 1, 3, "c" },
	} },
	{ id = "table", name = "Mesa", cost = 90, boxes = { { 0, 0, 0, 2, 1, 3, "d" } } },
	{ id = "chair", name = "Cadeira", cost = 45, boxes = {
		{ 0, 0, 0, 1, 1, 1, "d" }, { 0, 1, 0, 1, 1, 1, "d" },
	} },
	{ id = "sofa", name = "Sofa", cost = 160, boxes = { { 0, 0, 0, 3, 2, 1, "e" } } },
	{ id = "tv", name = "TV", cost = 200, boxes = { { 0, 0, 0, 2, 2, 1, "k" } } },
	{ id = "plant", name = "Planta", cost = 40, boxes = {
		{ 0, 0, 0, 1, 1, 1, "d" }, { 0, 1, 0, 1, 1, 1, "f" },
	} },
	{ id = "fence", name = "Cerca", cost = 30, boxes = { { 0, 0, 0, 3, 1, 1, "a" } } },
	{ id = "pool", name = "Piscina", cost = 900, boxes = { { 0, 0, 0, 4, 1, 3, "j" } } },
	{ id = "bbq", name = "Churrasqueira", cost = 320, boxes = {
		{ 0, 0, 0, 2, 1, 1, "k" }, { 0, 1, 0, 2, 1, 1, "x" },
	} },
	{ id = "wardrobe", name = "Guarda-Roupa", cost = 220, boxes = { { 0, 0, 0, 2, 2, 1, "d" } } },
}

function GameConfig.furniture_by_id(id)
	for _, item in ipairs(GameConfig.Furniture) do
		if item.id == id then return item end
	end
	return nil
end

return GameConfig
