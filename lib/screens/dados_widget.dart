import 'package:flutter/material.dart';
import '../models/rolagem.dart';

/// Mostra os dados SEPARADOS: toque num dado para re-rolá-lo.
/// Quem usa decide o que fazer em [aoRerrolar] (chamar r.rerrolar(i) e redesenhar).
class DadosRolados extends StatelessWidget {
  final Rolagem rolagem;
  final bool travado;
  final void Function(int indice) aoRerrolar;

  const DadosRolados({
    super.key,
    required this.rolagem,
    required this.travado,
    required this.aoRerrolar,
  });

  @override
  Widget build(BuildContext context) {
    final r = rolagem;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < r.dados.length; i++)
          ActionChip(
            avatar: const Icon(Icons.casino, size: 18),
            label: Text('${r.dados[i]}'),
            onPressed: (!travado && r.podeRerrolar) ? () => aoRerrolar(i) : null,
          ),
      ]),
      const SizedBox(height: 8),
      Text(r.rerrolagensTotal == 0
          ? 'Sem re-rolagens.'
          : 'Re-rolagens: ${r.rerrolagensRestantes} de ${r.rerrolagensTotal}'
              '${travado ? '' : ' (toque num dado para re-rolar)'}'),
      const SizedBox(height: 8),
      Text('Total: ${r.total}', style: Theme.of(context).textTheme.headlineSmall),
      Text(r.descricao),
    ]);
  }
}