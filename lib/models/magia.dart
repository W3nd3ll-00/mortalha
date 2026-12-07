import 'constantes.dart';

/// Magia pessoal (cada jogador cria as suas). Pode causar dano, curar ou
/// ser só um efeito ('outro').
class Magia {
  final String? id;
  String nome;
  String descricao;
  String efeito; // 'dano', 'cura' ou 'outro'
  int dadoQtd, dadoLados, dadoBonus;
  int custoPa, custoArc;
  String efeitoTexto;
  String duracaoTipo;
  int duracaoQtd;

  Magia({
    this.id,
    required this.nome,
    this.descricao = '',
    this.efeito = 'dano',
    this.dadoQtd = 1,
    this.dadoLados = 6,
    this.dadoBonus = 0,
    this.custoPa = 2,
    this.custoArc = 0,
    this.efeitoTexto = '',
    this.duracaoTipo = 'nenhuma',
    this.duracaoQtd = 1,
  });

  factory Magia.fromJson(Map<String, dynamic> j) => Magia(
        id: j['id'],
        nome: j['nome'],
        descricao: j['descricao'] ?? '',
        efeito: j['efeito'] ?? 'dano',
        dadoQtd: j['dado_qtd'] ?? 1,
        dadoLados: j['dado_lados'] ?? 6,
        dadoBonus: j['dado_bonus'] ?? 0,
        custoPa: j['custo_pa'] ?? 2,
        custoArc: j['custo_arc'] ?? 0,
        efeitoTexto: j['efeito_texto'] ?? '',
        duracaoTipo: j['duracao_tipo'] ?? 'nenhuma',
        duracaoQtd: j['duracao_qtd'] ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'nome': nome,
        'descricao': descricao,
        'efeito': efeito,
        'dado_qtd': dadoQtd,
        'dado_lados': dadoLados,
        'dado_bonus': dadoBonus,
        'custo_pa': custoPa,
        'custo_arc': custoArc,
        'efeito_texto': efeitoTexto,
        'duracao_tipo': duracaoTipo,
        'duracao_qtd': duracaoQtd,
      };

  String get resumo {
    final p = <String>[];
    if (efeito != 'outro') {
      p.add('${efeito == 'dano' ? 'Dano' : 'Cura'} '
          '${textoDado(dadoQtd, dadoLados, dadoBonus)}');
    }
    p.add('$custoPa PA');
    if (custoArc > 0) p.add('$custoArc ARC');
    return p.join(' · ');
  }
}