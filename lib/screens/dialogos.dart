import 'package:flutter/material.dart';

import '../models/constantes.dart';
import '../models/item.dart';
import '../models/magia.dart';
import '../services/catalogo_service.dart';
import 'form_efeito.dart';

void _aviso(BuildContext c, String t) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

/// Pergunta e, se confirmado, executa [acao]. Devolve true se excluiu.
Future<bool> confirmarExclusao(
  BuildContext context,
  String titulo,
  String texto,
  Future<void> Function() acao,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await acao();
    return true;
  } catch (e) {
    if (context.mounted) _aviso(context, 'Erro: $e');
    return false;
  }
}

IconData iconeCategoria(String c) => switch (c) {
  'Arma' => Icons.gavel,
  'Armadura' => Icons.shield,
  'Consumível' => Icons.science,
  _ => Icons.diamond,
};

/// Cria (atual == null) ou edita um item. Devolve o item salvo, ou null.
Future<Item?> dialogoItem(BuildContext context, [Item? atual]) async {
  final nome = TextEditingController(text: atual?.nome ?? '');
  final desc = TextEditingController(text: atual?.descricao ?? '');
  final peso = TextEditingController(text: atual?.peso.toString() ?? '0');
  final ca = TextEditingController(text: '${atual?.ca ?? 0}');
  final eq = TextEditingController(text: '${atual?.eq ?? 0}');
  final mt = TextEditingController(text: '${atual?.mt ?? 0}');
  final fe = FormEfeito(
    qtd: (atual?.dadoQtd ?? 0) > 0 ? atual!.dadoQtd : 1,
    lados: atual?.dadoLados ?? 6,
    bonus: atual?.dadoBonus ?? 0,
    custoPa: atual?.custoPa ?? 2,
    texto: atual?.efeitoTexto ?? '',
    duracaoTipo: atual?.duracaoTipo ?? 'nenhuma',
    duracaoQtd: atual?.duracaoQtd ?? 1,
    critQtd: atual?.critQtd ?? 0,
    critLados: atual?.critLados ?? 6,
    critBonus: atual?.critBonus ?? 0,
  );
  String categoria = atual?.categoria ?? categoriasItem.first;
  String efeitoConsumivel =
      (atual?.categoria == 'Consumível' && atual?.efeito == 'dano')
      ? 'dano'
      : 'cura';

  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setDialog) {
        final arma = categoria == 'Arma';
        final armadura = categoria == 'Armadura';
        final consumivel = categoria == 'Consumível';
        final causaDano = arma || (consumivel && efeitoConsumivel == 'dano');

        return AlertDialog(
          title: Text(atual == null ? 'Novo item' : 'Editar item'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nome,
                    decoration: const InputDecoration(labelText: 'Nome'),
                  ),
                  TextField(
                    controller: desc,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Descrição'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: categoria,
                    items: [
                      for (final c in categoriasItem)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => setDialog(() => categoria = v!),
                  ),
                  TextField(
                    controller: peso,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Peso'),
                  ),
                  if (armadura) ...[
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Bônus fixos ao equipar'),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FormEfeito.campoNum('CA', ca, largura: 70),
                        FormEfeito.campoNum('EQ', eq, largura: 70),
                        FormEfeito.campoNum('MT', mt, largura: 70),
                      ],
                    ),
                  ],
                  if (arma || consumivel) ...[
                    const SizedBox(height: 16),
                    if (consumivel)
                      DropdownButton<String>(
                        isExpanded: true,
                        value: efeitoConsumivel,
                        items: const [
                          DropdownMenuItem(
                            value: 'cura',
                            child: Text('Efeito: cura'),
                          ),
                          DropdownMenuItem(
                            value: 'dano',
                            child: Text('Efeito: dano'),
                          ),
                        ],
                        onChanged: (v) =>
                            setDialog(() => efeitoConsumivel = v!),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(arma ? 'Dano' : 'Dado do efeito'),
                    ),
                    const SizedBox(height: 8),
                    fe.dado(setDialog),
                    if (causaDano) ...[
                      const SizedBox(height: 12),
                      fe.critico(setDialog),
                    ],
                    const SizedBox(height: 8),
                    fe.custos(),
                    const SizedBox(height: 8),
                    fe.tempo(setDialog),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    ),
  );

  if (ok != true || nome.text.trim().isEmpty) return null;
  if (!context.mounted) return null;

  final arma = categoria == 'Arma';
  final consumivel = categoria == 'Consumível';
  final usaDado = arma || consumivel;
  final efeito = arma ? 'dano' : (consumivel ? efeitoConsumivel : 'nenhum');
  if (usaDado && fe.vQtd < 1) {
    _aviso(context, 'A quantidade de dados deve ser pelo menos 1.');
    return null;
  }

  final item = Item(
    id: atual?.id,
    nome: nome.text.trim(),
    descricao: desc.text.trim(),
    categoria: categoria,
    peso: double.tryParse(peso.text.replaceAll(',', '.')) ?? 0,
    efeito: efeito,
    dadoQtd: usaDado ? fe.vQtd : 0,
    dadoLados: fe.lados,
    dadoBonus: usaDado ? fe.vBonus : 0,
    custoPa: fe.vCustoPa,
    ca: categoria == 'Armadura' ? (int.tryParse(ca.text) ?? 0) : 0,
    eq: categoria == 'Armadura' ? (int.tryParse(eq.text) ?? 0) : 0,
    mt: categoria == 'Armadura' ? (int.tryParse(mt.text) ?? 0) : 0,
    efeitoTexto: usaDado ? fe.texto.text.trim() : '',
    duracaoTipo: usaDado ? fe.duracaoTipo : 'nenhuma',
    duracaoQtd: fe.vDuracaoQtd,
    critQtd: efeito == 'dano' ? fe.vCritQtd : 0,
    critLados: fe.critLados,
    critBonus: efeito == 'dano' ? fe.vCritBonus : 0,
  );
  try {
    if (atual == null) return await ItemService.instance.criar(item);
    await ItemService.instance.atualizar(item);
    return item;
  } catch (e) {
    if (context.mounted) _aviso(context, 'Erro: $e');
    return null;
  }
}

/// Cria (atual == null) ou edita uma magia. Devolve a magia salva, ou null.
Future<Magia?> dialogoMagia(BuildContext context, [Magia? atual]) async {
  final nome = TextEditingController(text: atual?.nome ?? '');
  final desc = TextEditingController(text: atual?.descricao ?? '');
  final fe = FormEfeito(
    qtd: (atual?.dadoQtd ?? 0) > 0 ? atual!.dadoQtd : 1,
    lados: atual?.dadoLados ?? 6,
    bonus: atual?.dadoBonus ?? 0,
    custoPa: atual?.custoPa ?? 2,
    custoArc: atual?.custoArc ?? 0,
    texto: atual?.efeitoTexto ?? '',
    duracaoTipo: atual?.duracaoTipo ?? 'nenhuma',
    duracaoQtd: atual?.duracaoQtd ?? 1,
  );
  String efeito = atual?.efeito ?? 'dano';

  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: Text(atual == null ? 'Nova magia' : 'Editar magia'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nome,
                  decoration: const InputDecoration(labelText: 'Nome'),
                ),
                TextField(
                  controller: desc,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Descrição'),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  isExpanded: true,
                  value: efeito,
                  items: const [
                    DropdownMenuItem(value: 'dano', child: Text('Causa dano')),
                    DropdownMenuItem(value: 'cura', child: Text('Cura')),
                    DropdownMenuItem(
                      value: 'outro',
                      child: Text('Outro efeito (sem dado)'),
                    ),
                  ],
                  onChanged: (v) => setDialog(() => efeito = v!),
                ),
                if (efeito != 'outro') ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(efeito == 'dano' ? 'Dano' : 'Cura'),
                  ),
                  const SizedBox(height: 8),
                  fe.dado(setDialog),
                ],
                if (efeito == 'dano') ...[
                  const SizedBox(height: 12),
                  fe.critico(setDialog),
                ],
                const SizedBox(height: 8),
                fe.custos(arc: true),
                const SizedBox(height: 8),
                fe.tempo(setDialog),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    ),
  );

  if (ok != true || nome.text.trim().isEmpty) return null;
  if (!context.mounted) return null;
  if (efeito != 'outro' && fe.vQtd < 1) {
    _aviso(context, 'A quantidade de dados deve ser pelo menos 1.');
    return null;
  }

  final m = Magia(
    id: atual?.id,
    nome: nome.text.trim(),
    descricao: desc.text.trim(),
    efeito: efeito,
    dadoQtd: efeito == 'outro' ? 0 : fe.vQtd,
    dadoLados: fe.lados,
    dadoBonus: efeito == 'outro' ? 0 : fe.vBonus,
    custoPa: fe.vCustoPa,
    custoArc: fe.vCustoArc,
    efeitoTexto: fe.texto.text.trim(),
    duracaoTipo: fe.duracaoTipo,
    duracaoQtd: fe.vDuracaoQtd,
  );
  try {
    if (atual == null) return await MagiaService.instance.criar(m);
    await MagiaService.instance.atualizar(m);
    return m;
  } catch (e) {
    if (context.mounted) _aviso(context, 'Erro: $e');
    return null;
  }
}
