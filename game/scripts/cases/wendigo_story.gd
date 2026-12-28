## Documentos e ficha do Caso 2. Nenhum texto conclui nada: cada resposta sai de
## dois ou mais papéis, e há pistas falsas contra o cozinheiro Tobias Remo.
## `stage` 0 é objeto sem relação com o caso (ou pista falsa), legível a qualquer hora.
extends RefCounted

const STAGE_TITLES := ["A primeira noite", "A segunda noite", "A terceira noite", "O que as leva"]

## Ficha: um trecho vale quando é curto, cita um termo de `accept` e nenhum de `reject`.
const SHEET: Array = [
	[
		{"id": "n1_quem", "label": "Quem sumiu", "accept": ["davi", "lobo"], "reject": ["remo", "rosa", "nora"]},
		{"id": "n1_onde", "label": "De onde", "accept": ["torre"], "reject": ["cozinha", "refeitório", "guincho"]},
		{"id": "n1_hora", "label": "A que horas", "accept": ["1h40"], "reject": ["23h", "1h10"]},
	],
	[
		{"id": "n2_quem", "label": "Quem sumiu", "accept": ["rosa", "quintela"], "reject": ["ivone", "nora", "remo"]},
		{"id": "n2_onde", "label": "De onde", "accept": ["varal"], "reject": ["cozinha", "cama", "barracão"]},
		{"id": "n2_hora", "label": "A que horas", "accept": ["4h15"], "reject": ["3h", "16h"]},
	],
	[
		{"id": "n3_quem", "label": "Quem sumiu", "accept": ["nora"], "reject": ["joaquim", "rosa", "remo"]},
		{"id": "n3_onde", "label": "De onde", "accept": ["cemitério", "memorial"], "reject": ["cozinha", "refeitório", "missa"]},
		{"id": "n3_hora", "label": "A que horas", "accept": ["19h30"], "reject": ["21h", "18h"]},
	],
	[
		{"id": "e_nome", "label": "Quem é", "accept": ["elias", "crane"], "reject": ["remo", "sarmento", "lobo"]},
		{"id": "e_cargo", "label": "O que era na mina", "accept": ["capataz"], "reject": ["cozinheiro", "operário", "gerente"]},
		{"id": "e_dias", "label": "Dias que resistiu", "accept": ["61", "sessenta e um"], "reject": ["1978"]},
	],
]

## Na ordem de WendigoMap.clue_points.
const DOCUMENTS: Array = [
	# 0–3: a primeira noite (acampamento e torre).
	{"name": "escala de plantão", "stage": 1, "hand": "ledger", "title": "Refeitório — escala de plantão",
		"text": "Torre, terça: cobre o homem do guincho. O rádio fica mudo até a madrugada para poupar o gerador. Quinta: ninguém. Faltam braços."},
	{"name": "ponto do guincho", "stage": 1, "hand": "print", "title": "Alojamento — ponto do guincho",
		"text": "Guincho, turno da noite. Davi Lobo: saiu terça para o plantão no alto do morro. Não bateu o retorno. Descontar do salário."},
	{"name": "caderno do rádio", "stage": 1, "hand": "note", "title": "Torre — caderno do rádio", "key": true,
		"text": "23h00, tudo calmo. 1h10, neve forte. Tem alguém me chamando lá embaixo, com a minha própria voz. Vou olhar só até a porta. O resto da folha está em branco."},
	{"name": "registro do gerador", "stage": 1, "hand": "rough", "title": "Armazém do acampamento — registro do gerador",
		"text": "Terça. 23h00: tanque cheio. 1h40: o fio da torre foi arrancado do poste, a três metros do chão. Ninguém subiu para religar."},
	# 4–8: a segunda noite (vila dos operários).
	{"name": "carta da vizinha", "stage": 2, "hand": "note", "title": "Barracão 1 — carta não enviada",
		"text": "Mãe, ouvi a moça da cama 4 levantar quando o sino da troca de turno tocou. Disse que o irmão pedia agasalho lá fora. Ela não tem irmão aqui."},
	{"name": "lista de camas", "stage": 2, "hand": "ledger", "title": "Barracão 2 — lista de camas",
		"text": "Cama 1: Ivone Paz. Cama 2: vaga. Cama 4: Rosa Quintela. Cama 5: Nora Sarmento, que dorme na enfermaria quando o frio aperta."},
	{"name": "regulamento do sino", "stage": 2, "hand": "print", "title": "Armazém da vila — regulamento",
		"text": "Sino da mina: troca de turno às 4h15 e às 16h. Quem ouvir o sino de madrugada sem estar na escala permaneça deitado."},
	{"name": "bilhete no prendedor", "stage": 2, "hand": "rough", "title": "Varal da lavanderia — bilhete no prendedor", "key": true,
		"text": "Quinta a Rosa estende. O lençol ficou meio pendurado. As pegadas dela param debaixo do varal, sem volta e sem marca de luta."},
	{"name": "diário da lavadeira", "stage": 2, "hand": "diary", "title": "Lavanderia — diário da lavadeira",
		"text": "Recolho antes do amanhecer porque a Rosa diz que de noite a mata responde. Ela jura que ouviu o próprio nome na voz do Davi."},
	# 9–12: a terceira noite (cemitério e trilha).
	{"name": "placa do memorial", "stage": 3, "hand": "sexton", "title": "Memorial — placa de 1978",
		"text": "Aos que ficaram embaixo: Joaquim Sarmento, Mário Dias, Abel Paiva, Rui Cunha. O quinto nome foi raspado da pedra a talhadeira."},
	{"name": "carta à mãe", "stage": 3, "hand": "diary", "title": "Cemitério — carta presa às flores", "key": true,
		"text": "Mãe, hoje é domingo e levo flores ao avô Joaquim no cemitério depois da missa das 18h. Volto antes da janta. Não se preocupe com as histórias."},
	{"name": "relógio de pulso", "stage": 3, "hand": "", "title": "Cemitério — relógio na neve",
		"text": "Relógio de moça, vidro rachado, ponteiros parados em 19h30. No fecho da pulseira, riscado com agulha: Nora."},
	{"name": "caderneta do Remo", "stage": 3, "hand": "ledger", "title": "Cabana da trilha — caderneta da cozinha",
		"text": "Domingo. Guardei o prato da moça Sarmento até as 21h. Não apareceu. Na terça foi o Davi, na quinta a Rosa. Ninguém quer ouvir o cozinheiro."},
	# 13–16: o que as leva (mina e escritório).
	{"name": "mapa riscado", "stage": 4, "hand": "rough", "title": "Galeria oeste — parede riscada",
		"text": "Riscos feitos a unha, um por dia: 61 ao todo. Depois do último, um sulco fundo que sobe até o teto."},
	{"name": "crachá", "stage": 4, "hand": "print", "title": "Vagonete — crachá enferrujado", "key": true,
		"text": "E. C. — turno B. No verso, arranhado: O frio não passa. A fome não passa. Só o fogo eu não aguento."},
	{"name": "folha de 1978", "stage": 4, "hand": "ledger", "title": "Escritório — folha de 1978",
		"text": "Turno B, capataz: Elias Crane. Último pagamento suspenso. Família não informada. Não há família."},
	{"name": "relatório do lacre", "stage": 4, "hand": "print", "title": "Cabana do rádio — relatório VF-17", "key": true,
		"text": "1978. Lacrar a galeria 3 com cinco dentro: quatro operários e o capataz. Parar a extração custa mais que a indenização."},
	# 17: aviso lido no nível de baixo, para escolher a galeria.
	{"name": "aviso de 1980", "stage": 4, "hand": "print", "title": "Nível inferior — aviso na parede",
		"text": "1980. Por ordem do consórcio as galerias foram renumeradas. A antiga 3 passa a ser a 1. A antiga 1 passa a ser a 3. A 2 não muda."},
	# 18–24: nada a ver com o caso, ou contra o cozinheiro.
	{"name": "bilhete anônimo", "stage": 0, "hand": "rough", "title": "Vila — bilhete sob a porta",
		"text": "Às 3h ouvi o Remo amolando as facas. Foi ele. Perguntem o que tem na panela e de onde veio."},
	{"name": "caderno de fiado", "stage": 0, "hand": "ledger", "title": "Cozinha — caderno de fiado",
		"text": "Carne de caça comprada na cidade, sem nota, escondida do fiscal. Três facas novas, fiado. Assino: T. Remo."},
	{"name": "calendário", "stage": 0, "hand": "", "title": "Barracão 3 — calendário de parede",
		"text": "Folhinha de uma loja de ferragens. Fevereiro circulado, com a palavra aniversário e um coração."},
	{"name": "desenho de criança", "stage": 0, "hand": "note", "title": "Barracão 4 — desenho",
		"text": "Um caminhão, um cachorro e uma casa com fumaça. Para o tio, volta logo."},
	{"name": "tabela do campeonato", "stage": 0, "hand": "print", "title": "Galpão do lenhador — tabela",
		"text": "Campeonato de truco do acampamento. A dupla da cozinha lidera. Aposta: um maço de cigarro por rodada."},
	{"name": "nota do caminhoneiro", "stage": 0, "hand": "note", "title": "Caminhão encalhado — nota no painel",
		"text": "Eixo quebrado. Fui a pé buscar peça antes da nevasca. Não mexam na carga de cal."},
	{"name": "santinho", "stage": 0, "hand": "diary", "title": "Capela da trilha — santinho",
		"text": "Santa Bárbara, protegei os que descem. No verso, uma receita de chá para tosse."},
]
