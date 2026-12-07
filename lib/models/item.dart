import 'constantes.dart';

/// Item pessoal. Arma tem dano (dados); Armadura tem CA/EQ/MT fixos;
/// Consumível pode curar (ou causar dano) e é gasto ao usar.
class Item {
  final String? id;
  final String? donoId;
  String nome;
  String descricao;
  String categoria;
  double peso;

  String efeito; // 'nenhum', 'dano' ou 'cura'
  int dadoQtd, dadoLados, dadoBonus;
  int custoPa;
  int ca, eq, mt; // bônus de armadura
  String efeitoTexto;
  String duracaoTipo; // 'nenhuma', 'turno', 'rodada', 'cena'
  int duracaoQtd;
  int critQtd, critLados, critBonus;

  Item({
    this.id,
    this.donoId,
    required this.nome,
    this.descricao = '',
    required this.categoria,
    this.peso = 0,
    this.efeito = 'nenhum',
    this.dadoQtd = 0,
    this.dadoLados = 6,
    this.dadoBonus = 0,
    this.critQtd = 0,
    this.critLados = 6,
    this.critBonus = 0,
    this.custoPa = 2,
    this.ca = 0,
    this.eq = 0,
    this.mt = 0,
    this.efeitoTexto = '',
    this.duracaoTipo = 'nenhuma',
    this.duracaoQtd = 1,
  });

  factory Item.fromJson(Map<String, dynamic> j) => Item(
    id: j['id'],
    donoId: j['dono_id'],
    nome: j['nome'],
    descricao: j['descricao'] ?? '',
    categoria: j['categoria'],
    peso: (j['peso'] as num).toDouble(),
    efeito: j['efeito'] ?? 'nenhum',
    dadoQtd: j['dado_qtd'] ?? 0,
    dadoLados: j['dado_lados'] ?? 6,
    dadoBonus: j['dado_bonus'] ?? 0,
    critQtd: j['crit_qtd'] ?? 0,
    critLados: j['crit_lados'] ?? 6,
    critBonus: j['crit_bonus'] ?? 0,
    custoPa: j['custo_pa'] ?? 2,
    ca: j['ca'] ?? 0,
    eq: j['eq'] ?? 0,
    mt: j['mt'] ?? 0,
    efeitoTexto: j['efeito_texto'] ?? '',
    duracaoTipo: j['duracao_tipo'] ?? 'nenhuma',
    duracaoQtd: j['duracao_qtd'] ?? 1,
  );

  Map<String, dynamic> toJson() => {
    'nome': nome,
    'descricao': descricao,
    'categoria': categoria,
    'peso': peso,
    'efeito': efeito,
    'dado_qtd': dadoQtd,
    'dado_lados': dadoLados,
    'dado_bonus': dadoBonus,
    'crit_qtd': critQtd,
    'crit_lados': critLados,
    'crit_bonus': critBonus,
    'custo_pa': custoPa,
    'ca': ca,
    'eq': eq,
    'mt': mt,
    'efeito_texto': efeitoTexto,
    'duracao_tipo': duracaoTipo,
    'duracao_qtd': duracaoQtd,
  };

  /// Linha de resumo para listas.
  String get resumo {
    final p = <String>[categoria, 'peso $peso'];
    if (efeito != 'nenhum') {
      p.add(
        '${efeito == 'dano' ? 'Dano' : 'Cura'} '
        '${textoDado(dadoQtd, dadoLados, dadoBonus)} · $custoPa PA',
      );
    }
    if (categoria == 'Armadura') p.add('CA +$ca · EQ +$eq · MT +$mt');
    return p.join(' · ');
  }
}

/// Item dentro da ficha: quantidade e se está equipado (armaduras).
class ItemDaFicha {
  final Item item;
  int quantidade;
  bool equipado;
  ItemDaFicha({
    required this.item,
    required this.quantidade,
    this.equipado = false,
  });
}
