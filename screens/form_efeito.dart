import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/constantes.dart';

/// Campos que itens e magias compartilham: dado, dano crítico, custos e duração.
class FormEfeito {
  final TextEditingController qtd,
      bonus,
      custoPa,
      custoArc,
      texto,
      duracaoQtd,
      critQtd,
      critBonus;
  int lados, critLados;
  String duracaoTipo;

  FormEfeito({
    int qtd = 1,
    this.lados = 6,
    int bonus = 0,
    int custoPa = 2,
    int custoArc = 0,
    String texto = '',
    this.duracaoTipo = 'nenhuma',
    int duracaoQtd = 1,
    int critQtd = 0,
    this.critLados = 6,
    int critBonus = 0,
  }) : qtd = TextEditingController(text: '$qtd'),
       bonus = TextEditingController(text: '$bonus'),
       custoPa = TextEditingController(text: '$custoPa'),
       custoArc = TextEditingController(text: '$custoArc'),
       texto = TextEditingController(text: texto),
       duracaoQtd = TextEditingController(text: '$duracaoQtd'),
       critQtd = TextEditingController(text: '$critQtd'),
       critBonus = TextEditingController(text: '$critBonus');

  static int _n(TextEditingController c, [int padrao = 0]) =>
      int.tryParse(c.text.trim()) ?? padrao;

  int get vQtd => _n(qtd, 1);
  int get vBonus => _n(bonus);
  int get vCustoPa => _n(custoPa);
  int get vCustoArc => _n(custoArc);
  int get vDuracaoQtd => _n(duracaoQtd, 1);
  int get vCritQtd => _n(critQtd);
  int get vCritBonus => _n(critBonus);

  static Widget campoNum(
    String rotulo,
    TextEditingController c, {
    double largura = 90,
  }) => SizedBox(
    width: largura,
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'-?\d*'))],
      decoration: InputDecoration(labelText: rotulo, isDense: true),
    ),
  );

  Widget _linhaDado(
    TextEditingController q,
    int valor,
    ValueChanged<int> aoLados,
    TextEditingController b,
  ) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      campoNum('Dados', q, largura: 70),
      const Text('d'),
      SizedBox(
        width: 90,
        child: DropdownButton<int>(
          isExpanded: true,
          value: valor,
          items: [
            for (final l in ladosDeDado)
              DropdownMenuItem(value: l, child: Text('$l')),
          ],
          onChanged: (v) => aoLados(v!),
        ),
      ),
      campoNum('Bônus', b, largura: 70),
    ],
  );

  /// Dado de dano/cura: "2 d6 + 1"
  Widget dado(StateSetter set) =>
      _linhaDado(qtd, lados, (v) => set(() => lados = v), bonus);

  /// Dano crítico (acerto 6-6-6). Com 0 dados, dobra o dano normal.
  Widget critico(StateSetter set) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Dano crítico (0 dados = dobra o dano normal)'),
      const SizedBox(height: 8),
      _linhaDado(
        critQtd,
        critLados,
        (v) => set(() => critLados = v),
        critBonus,
      ),
    ],
  );

  Widget custos({bool arc = false}) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      campoNum('Custo PA', custoPa, largura: 80),
      if (arc) campoNum('Custo ARC', custoArc, largura: 80),
    ],
  );

  Widget tempo(StateSetter set) => Column(
    children: [
      TextField(
        controller: texto,
        decoration: const InputDecoration(
          labelText: 'Efeito aplicado (texto, opcional)',
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 200,
            child: DropdownButton<String>(
              isExpanded: true,
              value: duracaoTipo,
              items: [
                for (final e in duracoes.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => set(() => duracaoTipo = v!),
            ),
          ),
          if (duracaoTipo == 'turno' || duracaoTipo == 'rodada')
            campoNum('Quantos', duracaoQtd, largura: 80),
        ],
      ),
    ],
  );
}
