import 'package:flutter/material.dart';
import '../models/constantes.dart';
import '../models/item.dart';
import '../services/catalogo_service.dart';
import 'form_efeito.dart';

/// "Meus itens". Arma = dano em dados; Armadura = CA/EQ/MT fixos;
/// Consumível = cura (ou dano) e some ao usar.
class ItensScreen extends StatefulWidget {
  const ItensScreen({super.key});

  @override
  State<ItensScreen> createState() => _ItensScreenState();
}

class _ItensScreenState extends State<ItensScreen> {
  late Future<List<Item>> _futuro = ItemService.instance.listarMeus();

  void _recarregar() =>
      setState(() => _futuro = ItemService.instance.listarMeus());

  void _aviso(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _editar([Item? atual]) async {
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

          return AlertDialog(
            title: Text(atual == null ? 'Novo item' : 'Editar item'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: nome,
                      decoration: const InputDecoration(labelText: 'Nome')),
                  TextField(
                      controller: desc,
                      maxLines: 2,
                      decoration:
                          const InputDecoration(labelText: 'Descrição')),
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Peso')),
                  if (armadura) ...[
                    const SizedBox(height: 16),
                    const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Bônus fixos ao equipar')),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FormEfeito.campoNum('CA', ca, largura: 70),
                      FormEfeito.campoNum('EQ', eq, largura: 70),
                      FormEfeito.campoNum('MT', mt, largura: 70),
                    ]),
                  ],
                  if (arma || consumivel) ...[
                    const SizedBox(height: 16),
                    if (consumivel)
                      DropdownButton<String>(
                        isExpanded: true,
                        value: efeitoConsumivel,
                        items: const [
                          DropdownMenuItem(
                              value: 'cura', child: Text('Efeito: cura')),
                          DropdownMenuItem(
                              value: 'dano', child: Text('Efeito: dano')),
                        ],
                        onChanged: (v) =>
                            setDialog(() => efeitoConsumivel = v!),
                      ),
                    Align(
                        alignment: Alignment.centerLeft,
                        child: Text(arma ? 'Dano' : 'Dado do efeito')),
                    const SizedBox(height: 8),
                    fe.dado(setDialog),
                    const SizedBox(height: 8),
                    fe.custos(),
                    const SizedBox(height: 8),
                    fe.tempo(setDialog),
                  ],
                ]),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Salvar')),
            ],
          );
        },
      ),
    );

    if (ok != true || nome.text.trim().isEmpty) return;

    final arma = categoria == 'Arma';
    final consumivel = categoria == 'Consumível';
    final usaDado = arma || consumivel;
    if (usaDado && fe.vQtd < 1) {
      _aviso('A quantidade de dados deve ser pelo menos 1.');
      return;
    }

    final item = Item(
      id: atual?.id,
      nome: nome.text.trim(),
      descricao: desc.text.trim(),
      categoria: categoria,
      peso: double.tryParse(peso.text.replaceAll(',', '.')) ?? 0,
      efeito: arma ? 'dano' : (consumivel ? efeitoConsumivel : 'nenhum'),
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
    );
    try {
      if (atual == null) {
        await ItemService.instance.criar(item);
      } else {
        await ItemService.instance.atualizar(item);
      }
      _recarregar();
    } catch (e) {
      if (mounted) _aviso('Erro: $e');
    }
  }

  Future<void> _excluir(Item i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir item?'),
        content: Text('"${i.nome}" também sairá das fichas que o usam.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Excluir')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ItemService.instance.excluir(i.id!);
      _recarregar();
    } catch (e) {
      if (mounted) _aviso('Erro: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meus itens')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editar(),
        tooltip: 'Novo item',
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Item>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Erro: ${snap.error}'));
          final itens = snap.data!;
          if (itens.isEmpty) {
            return const Center(child: Text('Você ainda não criou itens.'));
          }
          return ListView.builder(
            itemCount: itens.length,
            itemBuilder: (context, i) {
              final it = itens[i];
              return ListTile(
                title: Text(it.nome),
                subtitle: Text(it.resumo),
                onTap: () => _editar(it),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => _excluir(it),
                ),
              );
            },
          );
        },
      ),
    );
  }
}