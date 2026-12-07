import 'constantes.dart';
import 'habilidade.dart';
import 'item.dart';
import 'magia.dart';
import 'tempo.dart';
import 'rolagem.dart';

enum TipoFicha {
  personagem('personagem'),
  criatura('criatura');

  final String valorBanco;
  const TipoFicha(this.valorBanco);

  static TipoFicha doBanco(String v) =>
      TipoFicha.values.firstWhere((t) => t.valorBanco == v);
}

/// Uma opção de ação: uma arma/poção do inventário ou uma magia.
class Fonte {
  final String nome;
  final String rotulo; // "Arma", "Consumível x2", "Magia"
  final String? itemId;
  final String? magiaId;
  final int qtd, lados, bonus, custoPa, custoArc;
  final int critQtd, critLados, critBonus;

  Fonte({
    required this.nome,
    required this.rotulo,
    this.itemId,
    this.magiaId,
    required this.qtd,
    required this.lados,
    required this.bonus,
    this.critQtd = 0,
    this.critLados = 6,
    this.critBonus = 0,
    required this.custoPa,
    this.custoArc = 0,
  });

  String get dado => textoDado(qtd, lados, bonus);

  Rolagem rolarDano({bool critico = false}) {
    if (!critico)
      return Rolagem(lados: lados, quantidade: qtd, modificador: bonus);
    if (critQtd > 0) {
      return Rolagem(
        lados: critLados,
        quantidade: critQtd,
        modificador: critBonus,
      );
    }
    return Rolagem(lados: lados, quantidade: qtd * 2, modificador: bonus);
  }

  // Igualdade pelo id: o Dropdown precisa reconhecer a mesma fonte.
  @override
  bool operator ==(Object o) =>
      o is Fonte && o.itemId == itemId && o.magiaId == magiaId;
  @override
  int get hashCode => Object.hash(itemId, magiaId);
}

/// Ficha única: serve para Personagens e Criaturas.
class Ficha {
  final String? id;
  final String? usuarioId;
  final String? donoNome;
  String? mesaId;
  String? mesaNome;
  String punicao;

  TipoFicha tipo;
  bool racional;

  String nome;
  String classe;
  int? idade;
  String imagemUrl; // só o link (a imagem fica hospedada fora do banco)

  int pv, arc, pa, mt, eq, ca, pvMax, arcMax;
  String fraquezas;
  String resistencias;
  String anotacoes;

  Map<String, int> atributos;
  Map<String, int> modificadores;
  List<ItemDaFicha> itens;
  List<Magia> magias;
  List<Habilidade> habilidades;
  List<Efeito> efeitos;

  Ficha({
    this.id,
    this.usuarioId,
    this.donoNome,
    this.mesaId,
    this.mesaNome,
    this.tipo = TipoFicha.personagem,
    this.racional = true,
    required this.nome,
    this.classe = '',
    this.idade,
    this.imagemUrl = '',
    this.pv = 0,
    this.arc = 0,
    this.pvMax = 0,
    this.arcMax = 0,
    this.pa = 0,
    this.mt = 0,
    this.eq = 0,
    this.ca = 0,
    this.fraquezas = '',
    this.resistencias = '',
    this.punicao = '',
    this.anotacoes = '',
    Map<String, int>? atributos,
    Map<String, int>? modificadores,
    List<ItemDaFicha>? itens,
    List<Magia>? magias,
    List<Habilidade>? habilidades,
    List<Efeito>? efeitos,
  }) : atributos = atributos ?? atributosIniciais(),
       modificadores =
           modificadores ?? modificadoresIniciais(racional: racional),
       itens = itens ?? [],
       magias = magias ?? [],
       habilidades = habilidades ?? [],
       efeitos = efeitos ?? [];

  // ---------- Regras de exibição ----------
  bool get temInventario => tipo == TipoFicha.personagem || racional;

  List<String> get nomesModificadores =>
      (tipo == TipoFicha.personagem || racional)
      ? nomesModificadoresCompletos
      : nomesModificadoresIrracionais;

  // ---------- Bônus das armaduras equipadas ----------
  int _somaArmaduras(int Function(Item) campo) => itens
      .where((x) => x.equipado && x.item.categoria == 'Armadura')
      .fold(0, (a, x) => a + campo(x.item));

  int get bonusCa => _somaArmaduras((i) => i.ca);
  int get bonusEq => _somaArmaduras((i) => i.eq);
  int get bonusMt => _somaArmaduras((i) => i.mt);

  /// Opções de ação para 'dano' ou 'cura': armas/poções com dado + magias.
  List<Fonte> fontes(String efeito) => [
    for (final i in itens)
      if (i.item.efeito == efeito && i.item.dadoQtd > 0)
        Fonte(
          nome: i.item.nome,
          rotulo: i.item.categoria == 'Consumível'
              ? 'Consumível x${i.quantidade}'
              : i.item.categoria,
          itemId: i.item.id,
          qtd: i.item.dadoQtd,
          lados: i.item.dadoLados,
          bonus: i.item.dadoBonus,
          critQtd: i.item.critQtd,
          critLados: i.item.critLados,
          critBonus: i.item.critBonus,
          custoPa: i.item.custoPa,
        ),
    for (final m in magias)
      if (m.efeito == efeito && m.dadoQtd > 0)
        Fonte(
          nome: m.nome,
          rotulo: 'Magia',
          magiaId: m.id,
          qtd: m.dadoQtd,
          lados: m.dadoLados,
          bonus: m.dadoBonus,
          custoPa: m.custoPa,
          custoArc: m.custoArc,
        ),
  ];

  // ---------- Conversão com o banco ----------
  factory Ficha.fromJson(Map<String, dynamic> json) {
    final listaItens = (json['ficha_itens'] as List?) ?? [];
    final listaMagias = (json['ficha_magias'] as List?) ?? [];
    final listaHabs = (json['ficha_habilidades'] as List?) ?? [];
    final listaEfeitos = (json['efeitos'] as List?) ?? [];

    return Ficha(
      id: json['id'],
      usuarioId: json['usuario_id'],
      donoNome: (json['profiles'] as Map?)?['nome'],
      mesaId: json['mesa_id'],
      mesaNome: (json['mesas'] as Map?)?['nome'],
      tipo: TipoFicha.doBanco(json['tipo']),
      racional: json['racional'],
      nome: json['nome'],
      classe: json['classe'] ?? '',
      idade: json['idade'],
      imagemUrl: json['imagem_url'] ?? '',
      pv: json['pv'],
      arc: json['arc'],
      pvMax: json['pv'],
      arcMax: json['arc'],
      pa: json['pa'],
      mt: json['mt'],
      eq: json['eq'],
      ca: json['ca'] ?? 0,
      fraquezas: json['fraquezas'] ?? '',
      resistencias: json['resistencias'] ?? '',
      anotacoes: json['anotacoes'] ?? '',
      punicao: json['punicao'] ?? '',
      atributos: mapaInt(json['atributos']),
      modificadores: mapaInt(json['modificadores']),
      itens: listaItens
          .where((e) => e['itens'] != null)
          .map<ItemDaFicha>(
            (e) => ItemDaFicha(
              item: Item.fromJson(e['itens']),
              quantidade: e['quantidade'],
              equipado: e['equipado'] ?? false,
            ),
          )
          .toList(),
      magias: listaMagias
          .where((e) => e['magias'] != null)
          .map<Magia>((e) => Magia.fromJson(e['magias']))
          .toList(),
      habilidades: listaHabs
          .where((e) => e['habilidades'] != null)
          .map<Habilidade>((e) => Habilidade.fromJson(e['habilidades']))
          .toList(),
      efeitos: listaEfeitos.map<Efeito>((e) => Efeito.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'mesa_id': mesaId,
    'tipo': tipo.valorBanco,
    'racional': racional,
    'nome': nome,
    'classe': classe,
    'idade': idade,
    'imagem_url': imagemUrl,
    'pv': pv,
    'arc': arc,
    'pv_max': pvMax,
    'arc_max': arcMax,
    'pa': pa,
    'mt': mt,
    'eq': eq,
    'ca': ca,
    'fraquezas': fraquezas,
    'resistencias': resistencias,
    'punicao': punicao,
    'anotacoes': anotacoes,
    'atributos': atributos,
    'modificadores': modificadores,
  };
}
