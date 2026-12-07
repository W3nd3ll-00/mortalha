/// Nomes usados nas fichas. As chaves precisam ser IDÊNTICAS às do banco.
const nomesAtributos = [
  'Força', 'Resistência', 'Destreza', 'Intelecto', 'Lábia', 'Arcana',
];

const nomesModificadoresCompletos = [
  'Acrobacia', 'Acuidade', 'Arcanismo', 'Artes', 'Atletismo', 'Carisma',
  'Combate', 'Sabedoria', 'Atualidades', 'História', 'Espiritismo', 'Controle',
  'Domesticação', 'Engenharia', 'Furtividade', 'Improviso', 'Intimidação',
  'Intuição', 'Medicina', 'Mira', 'Percepção', 'Pilotagem', 'Química',
  'Resiliência', 'Sobrevivência', 'Vontade', 'Iniciativa',
];

const nomesModificadoresIrracionais = [
  'Acrobacia', 'Arcanismo', 'Atletismo', 'Carisma', 'Combate', 'Espiritismo',
  'Domesticação', 'Furtividade', 'Intimidação', 'Mira', 'Percepção',
  'Resiliência', 'Vontade', 'Iniciativa',
];

/// Atributo ligado a cada modificador (seu valor = re-rolagens permitidas).
const atributoDoModificador = {
  'Acrobacia': 'Destreza', 'Acuidade': 'Destreza', 'Arcanismo': 'Arcana',
  'Artes': 'Intelecto', 'Atletismo': 'Resistência', 'Carisma': 'Lábia',
  'Combate': 'Força', 'Sabedoria': 'Intelecto', 'Atualidades': 'Intelecto',
  'História': 'Intelecto', 'Espiritismo': 'Arcana', 'Controle': 'Destreza',
  'Domesticação': 'Lábia', 'Engenharia': 'Intelecto', 'Furtividade': 'Destreza',
  'Improviso': 'Destreza', 'Intimidação': 'Lábia', 'Intuição': 'Intelecto',
  'Medicina': 'Intelecto', 'Mira': 'Destreza', 'Percepção': 'Destreza',
  'Pilotagem': 'Destreza', 'Química': 'Intelecto', 'Resiliência': 'Resistência',
  'Sobrevivência': 'Intelecto', 'Vontade': 'Intelecto',
  'Iniciativa': 'Destreza',
};

const categoriasItem = ['Arma', 'Armadura', 'Consumível', 'Acessório'];
const ladosDeDado = [4, 6, 8, 10, 12, 20, 100];

/// Duração dos efeitos, medida pelo "tempo" do sistema.
const duracoes = {
  'nenhuma': 'Sem duração',
  'turno': 'Turnos',
  'rodada': 'Rodadas',
  'cena': 'Até o fim da cena',
};

Map<String, int> atributosIniciais() => {
      for (final nome in nomesAtributos) nome: 1,
    };

Map<String, int> modificadoresIniciais({bool racional = true}) => {
      for (final nome in racional
          ? nomesModificadoresCompletos
          : nomesModificadoresIrracionais)
        nome: 0,
    };

Map<String, int> mapaInt(dynamic json) {
  if (json is! Map) return {};
  return {
    for (final e in json.entries) e.key as String: (e.value as num).toInt(),
  };
}

/// "2d6+1", "1d8", "3d6-2"
String textoDado(int qtd, int lados, int bonus) {
  final b = bonus == 0 ? '' : (bonus > 0 ? '+$bonus' : '$bonus');
  return qtd > 0 ? '${qtd}d$lados$b' : '$bonus';
}