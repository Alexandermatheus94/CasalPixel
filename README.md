CASAL PIXEL - jogo Roblox 2 jogadores (Luau)
================================================

COMO ABRIR
1. Abra o Roblox Studio (PC).
2. File > Open from File... > escolha CasalPixel.rbxlx
   (nas opcoes de tipo de arquivo deixe em "Roblox Place Files (*.rbxl, *.rbxlx)").
3. Aperte F5 / Play para testar no Studio.
4. Para jogar com a dupla de verdade: File > Publish to Roblox (cria o jogo na sua conta)
   e entre voce + a outra pessoa pelo celular ou PC. O servidor emparelha os dois
   jogadores em um casal: banco, reputacao, lote e casa sao compartilhados.

O ARQUIVO .rbxlx E O MESMO FORMATO DO .rbxl
- .rbxl e o formato binario do Studio, .rbxlx e o mesmo jogo em XML.
- O Studio abre, edita e salva .rbxlx exatamente igual ao .rbxl.
- Depois de abrir, se quiser salvar como .rbxl: File > Save to File... > escolha
  "Roblox Place Files (*.rbxl)" no final do nome.

O QUE TEM NO JOGO
- Rua inteira feita em voxels de 2 studs (tudo pixelado): asfalto, calcada, faixas,
  lotes, arvores, postes com luz, lojas de emprego, spawn.
- Casal (2 players): banco compartilhado, reputacao compartilhada, salario passivo
  a cada 45s e bonus de confianca.
- 7 empregos em ordem de dinheiro/reputacao:
  Vendinha de Frutas (0) > Supermercado (30) > Entregas de Bike (110) >
  Faxina de Escritorio (260) > Cozinha do Bairro (520) > Motorista de App (860) >
  Corretor de Terrenos (1300).
  Cada um tem um minigame proprio (achar item ou parar o ponteiro no tempo).
- 6 lotes de 32x32 studs a venda (R$ 550 + 150 por lote).
- Construcao celula por celula (2 studs): modo construcao liga um bloco fantasma,
  clique coloca, botao direito apaga e devolve metade do custo.
- Casa pronta (planta 8x6 com porta, janelas e telhado em piramide) por ~R$ 700.
- Pintar paredes (custa 1 por bloco pintado), apagar tudo, 10 moveis (cama, sofa,
  TV, piscina, churrasqueira...).
- Save automatico no DataStore (casal salvo pelo id de quem criou).

ESTRUTURA DO PROJETO (pasta src/)
- src/shared/  PixelCore, GameConfig, Net, StreetMaps  (ReplicatedStorage)
- src/server/  World, State, Economy, Build e init.server  (ServerScriptService)
- src/client/  UiKit, JobWindow, BuildWindow e init.client (StarterPlayerScripts)
- src/gen_rbxlx.pl  gera o CasalPixel.rbxlx a partir de src/ (rode com perl)

AJUSTES RAPIDOS (src/shared/GameConfig.luau)
- START_MONEY, PLOT_BASE_PRICE, payMin/payMax, rep e unlock de cada emprego,
  custo dos moveis e o custo dos blocos em src/shared/PixelCore.luau.
- Depois de editar, rode: perl src/gen_rbxlx.pl para regerar o .rbxlx.
