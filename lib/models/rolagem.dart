import 'dart:math';

/// Uma rolagem de dados. Cada dado é guardado separadamente (discriminado)
/// para o jogador decidir qual re-rolar.
class Rolagem {
  static final Random _rng = Random.secure();

  final int lados;
  final List<int> dados;
  final int modificador;
  final String? nomeModificador;
  final int rerrolagensTotal; // vem do atributo ligado ao modificador
  int rerrolagensUsadas = 0;

  Rolagem({
    required this.lados,
    required int quantidade,
    this.modificador = 0,
    this.nomeModificador,
    this.rerrolagensTotal = 0,
  }) : dados = List.generate(quantidade, (_) => _rng.nextInt(lados) + 1);

  int get rerrolagensRestantes => rerrolagensTotal - rerrolagensUsadas;
  bool get podeRerrolar => rerrolagensRestantes > 0;
  int get soma => dados.fold(0, (a, b) => a + b);
  int get total => soma + modificador;

  /// Re-rola UM dado (o de índice i). Gasta uma re-rolagem.
  bool rerrolar(int i) {
    if (!podeRerrolar) return false;
    dados[i] = _rng.nextInt(lados) + 1;
    rerrolagensUsadas++;
    return true;
  }

  /// Texto para o registro da mesa. Ex.: "3d6 [4, 2, 6] + Combate 2 = 14"
  String get descricao {
    final sb = StringBuffer('${dados.length}d$lados [${dados.join(', ')}]');
    if (modificador != 0 || nomeModificador != null) {
      sb.write(' ${modificador < 0 ? '-' : '+'} ');
      if (nomeModificador != null) sb.write('$nomeModificador ');
      sb.write(modificador.abs());
    }
    sb.write(' = $total');
    if (rerrolagensUsadas > 0) sb.write(' ($rerrolagensUsadas re-rolagens)');
    return sb.toString();
  }
}