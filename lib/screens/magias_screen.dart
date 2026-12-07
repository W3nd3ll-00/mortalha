import 'package:flutter/material.dart';
import '../models/magia.dart';
import '../services/catalogo_service.dart';
import 'form_efeito.dart';

/// "Minhas magias": cada jogador cria as suas (como os itens).
class MagiasScreen extends StatefulWidget {
  const MagiasScreen({super.key});

  @override
  State<MagiasScreen> createState() => _MagiasScreenState();
}

class _MagiasScreenState extends State<MagiasScreen> {
  late Future<List<Magia>> _futuro = MagiaService.instance.listarMinhas();

  void _recarregar() =>
      setState(() => _futuro = MagiaService.instance.listarMinhas());

  void _aviso(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _editar([Magia? atual]) async {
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
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: nome,
                    decoration: const InputDecoration(labelText: 'Nome')),
                TextField(
                    controller: desc,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Descrição')),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  isExpanded: true,
                  value: efeito,
                  items: const [
                    DropdownMenuItem(value: 'dano', child: Text('Causa dano')),
                    DropdownMenuItem(value: 'cura', child: Text('Cura')),
                    DropdownMenuItem(
                        value: 'outro', child: Text('Outro efeito (sem dado)')),
                  ],
                  onChanged: (v) => setDialog(() => efeito = v!),
                ),
                if (efeito != 'outro') ...[
                  const SizedBox(height: 8),
                  Align(
                      alignment: Alignment.centerLeft,
                      child: Text(efeito == 'dano' ? 'Dano' : 'Cura')),
                  const SizedBox(height: 8),
                  fe.dado(setDialog),
                ],
                const SizedBox(height: 8),
                fe.custos(arc: true),
                const SizedBox(height: 8),
                fe.tempo(setDialog),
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
        ),
      ),
    );

    if (ok != true || nome.text.trim().isEmpty) return;
    if (efeito != 'outro' && fe.vQtd < 1) {
      _aviso('A quantidade de dados deve ser pelo menos 1.');
      return;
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
      if (atual == null) {
        await MagiaService.instance.criar(m);
      } else {
        await MagiaService.instance.atualizar(m);
      }
      _recarregar();
    } catch (e) {
      if (mounted) _aviso('Erro: $e');
    }
  }

  Future<void> _excluir(Magia m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir magia?'),
        content: Text('"${m.nome}" também sairá das fichas que a conhecem.'),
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
      await MagiaService.instance.excluir(m.id!);
      _recarregar();
    } catch (e) {
      if (mounted) _aviso('Erro: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Minhas magias')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editar(),
        tooltip: 'Nova magia',
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Magia>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Erro: ${snap.error}'));
          final lista = snap.data!;
          if (lista.isEmpty) {
            return const Center(child: Text('Você ainda não criou magias.'));
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, i) => ListTile(
              title: Text(lista[i].nome),
              subtitle: Text(lista[i].resumo),
              onTap: () => _editar(lista[i]),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => _excluir(lista[i]),
              ),
            ),
          );
        },
      ),
    );
  }
}