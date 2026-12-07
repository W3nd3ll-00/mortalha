/// Habilidade/magia. mesaId == null significa GLOBAL (criada pelo moderador).
class Habilidade {
  final String? id;
  String? mesaId;
  final String? mesaNome;
  String nome;
  String descricao;
  String custo;
  String cooldown;
  String para; // 'ambos', 'personagem' ou 'criatura'

  Habilidade({
    this.id,
    this.mesaId,
    this.mesaNome,
    required this.nome,
    this.descricao = '',
    this.custo = '',
    this.cooldown = '',
    this.para = 'ambos',
  });

  factory Habilidade.fromJson(Map<String, dynamic> json) => Habilidade(
        id: json['id'],
        mesaId: json['mesa_id'],
        mesaNome: (json['mesas'] as Map?)?['nome'],
        nome: json['nome'],
        descricao: json['descricao'] ?? '',
        custo: json['custo'] ?? '',
        cooldown: json['cooldown'] ?? '',
        para: json['para'] ?? 'ambos',
      );

  Map<String, dynamic> toJson() => {
        'mesa_id': mesaId,
        'nome': nome,
        'descricao': descricao,
        'custo': custo,
        'cooldown': cooldown,
        'para': para,
      };
}