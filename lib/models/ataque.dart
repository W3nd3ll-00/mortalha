/// Um ataque que passou da CA e aguarda reação / dano (tabela "ataques").
class Ataque {
  final String id, mesaId, atacanteId, alvoId, atacanteNome, alvoNome;
  final String status, resumo;
  final String? reacao, quemDana;
  final int acerto, bloqueio;
  final bool acertoMaximo, critico;

  Ataque({
    required this.id,
    required this.mesaId,
    required this.atacanteId,
    required this.alvoId,
    required this.atacanteNome,
    required this.alvoNome,
    required this.status,
    required this.resumo,
    required this.acerto,
    required this.bloqueio,
    required this.acertoMaximo,
    required this.critico,
    this.reacao,
    this.quemDana,
  });

  factory Ataque.fromJson(Map<String, dynamic> j) => Ataque(
        id: j['id'],
        mesaId: j['mesa_id'],
        atacanteId: j['atacante_id'],
        alvoId: j['alvo_id'],
        atacanteNome: j['atacante_nome'] ?? '',
        alvoNome: j['alvo_nome'] ?? '',
        status: j['status'],
        resumo: j['resumo'] ?? '',
        acerto: j['acerto'],
        bloqueio: j['bloqueio'] ?? 0,
        acertoMaximo: j['acerto_maximo'] ?? false,
        critico: j['critico'] ?? false,
        reacao: j['reacao'],
        quemDana: j['quem_dana'],
      );

  bool get terminou =>
      status == 'concluido' || status == 'esquivado' || status == 'cancelado';
}