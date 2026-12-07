/// Alguém dentro de uma mesa.
class Membro {
  final String usuarioId;
  final String nome;
  final String papel; // 'mestre' ou 'jogador'
  Membro({required this.usuarioId, required this.nome, required this.papel});
}

/// Uma mesa (grupo de jogo): um mestre + jogadores.
class Mesa {
  final String id;
  final String nome;
  final String codigo; // código de convite
  final List<Membro> membros;
  final String? meuPapel; // null = não sou membro (ex.: moderador olhando)

  Mesa({
    required this.id,
    required this.nome,
    required this.codigo,
    required this.membros,
    this.meuPapel,
  });

  bool get souMestre => meuPapel == 'mestre';

  factory Mesa.fromJson(Map<String, dynamic> json, String meuId) {
    final membros = ((json['mesa_membros'] as List?) ?? [])
        .map((m) => Membro(
              usuarioId: m['usuario_id'],
              nome: (m['profiles'] as Map?)?['nome'] ?? '?',
              papel: m['papel'],
            ))
        .toList();
    final eu = membros.where((m) => m.usuarioId == meuId);
    return Mesa(
      id: json['id'],
      nome: json['nome'],
      codigo: json['codigo'],
      membros: membros,
      meuPapel: eu.isEmpty ? null : eu.first.papel,
    );
  }
}

/// Possível alvo de uma ação de combate.
/// Possível alvo de uma ação de combate.
class Alvo {
  final String id;
  final String nome;
  final String tipo; // 'personagem' ou 'criatura'
  final int? pv; // null quando o PV está escondido de você
  final String imagemUrl;

  Alvo({
    required this.id,
    required this.nome,
    required this.tipo,
    this.pv,
    this.imagemUrl = '',
  });

  factory Alvo.fromJson(Map<String, dynamic> j) => Alvo(
        id: j['id'],
        nome: j['nome'],
        tipo: j['tipo'],
        pv: j['pv'],
        imagemUrl: j['imagem_url'] ?? '',
      );
}