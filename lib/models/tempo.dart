/// Efeito ativo numa ficha. A duração é medida em turnos, rodadas ou cena.
class Efeito {
  final String id;
  final String nome;
  final String descricao;
  final String duracaoTipo; // 'turno', 'rodada' ou 'cena'
  final int restante;

  Efeito({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.duracaoTipo,
    required this.restante,
  });

  factory Efeito.fromJson(Map<String, dynamic> j) => Efeito(
        id: j['id'],
        nome: j['nome'],
        descricao: j['descricao'] ?? '',
        duracaoTipo: j['duracao_tipo'],
        restante: j['restante'] ?? 1,
      );

  String get duracao => switch (duracaoTipo) {
        'cena' => 'até o fim da cena',
        'turno' => '$restante turno(s)',
        _ => '$restante rodada(s)',
      };
}

/// Estado de um combate (uma linha da tabela "combates").
class Combate {
  final String id;
  final String mesaId;
  final int rodada;
  final int turnoAtual; // "ordem" de quem está na vez
  final String aviso;
  final String? avisoEm;

  Combate({
    required this.id,
    required this.mesaId,
    required this.rodada,
    required this.turnoAtual,
    required this.aviso,
    this.avisoEm,
  });

  factory Combate.fromJson(Map<String, dynamic> j) => Combate(
        id: j['id'],
        mesaId: j['mesa_id'],
        rodada: j['rodada'],
        turnoAtual: j['turno_atual'],
        aviso: j['aviso'] ?? '',
        avisoEm: j['aviso_em'],
      );
}

/// Quem participa do combate, na ordem de iniciativa.
class Participante {
  final String fichaId;
  final String nome;
  final String tipo;
  final int dado, bonus, iniciativa, ordem, paAtual;
  final String imagemUrl; // 1) campo

  Participante({
    required this.fichaId,
    required this.nome,
    required this.tipo,
    required this.dado,
    required this.bonus,
    required this.iniciativa,
    required this.ordem,
    required this.paAtual,
    this.imagemUrl = '', // 2) construtor
  });

  factory Participante.fromJson(Map<String, dynamic> j) => Participante(
        fichaId: j['ficha_id'],
        nome: j['ficha_nome'],
        tipo: j['tipo'],
        dado: j['dado'],
        bonus: j['bonus'],
        iniciativa: j['iniciativa'],
        ordem: j['ordem'],
        paAtual: j['pa_atual'],
        imagemUrl: j['imagem_url'] ?? '', // 3) leitura do banco
      );
}