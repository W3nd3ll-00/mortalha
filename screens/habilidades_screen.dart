import 'package:flutter/material.dart';
import '../models/habilidade.dart';
import '../models/mesa.dart';
import '../services/app_state.dart';
import '../services/catalogo_service.dart';
import 'dialogos.dart';

/// Aba "Habilidades" da mesa: as da mesa + as globais.
/// O mestre cadastra as da mesa; o moderador também pode criar globais.
class HabilidadesTab extends StatefulWidget {
  final Mesa mesa;
  final bool gerencia;
  const HabilidadesTab({super.key, required this.mesa, required this.gerencia});

  @override
  State<HabilidadesTab> createState() => _HabilidadesTabState();
}

class _HabilidadesTabState extends State<HabilidadesTab> {
  late Future<List<Habilidade>> _futuro = _carregar();

  Future<List<Habilidade>> _carregar() async {
    final todas = await HabilidadeService.instance.listar();
    return todas
        .where((h) => h.mesaId == null || h.mesaId == widget.mesa.id)
        .toList();
  }

  void _recarregar() {
    setState(() {
      _futuro = _carregar();
    });
  }

  bool get _moderador => AppState.instance.usuarioLogado!.isModerador;

  /// Mestre gerencia as da mesa; só o moderador mexe nas globais.
  bool _pode(Habilidade h) => widget.gerencia && (h.mesaId != null || _moderador);

  void _aviso(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _editar([Habilidade? atual]) async {
    final nome = TextEditingController(text: atual?.nome ?? '');
    final desc = TextEditingController(text: atual?.descricao ?? '');
    final custo = TextEditingController(text: atual?.custo ?? '');
    final cooldown = TextEditingController(text: atual?.cooldown ?? '');
    String para = atual?.para ?? 'ambos';
    bool global = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(atual == null ? 'Nova habilidade' : 'Editar habilidade'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: nome,
                    decoration: const InputDecoration(labelText: 'Nome')),
                TextField(
                    controller: desc,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Descrição')),
                TextField(
                    controller: custo,
                    decoration: const InputDecoration(labelText: 'Custo')),
                TextField(
                    controller: cooldown,
                    decoration: const InputDecoration(labelText: 'Cooldown')),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  isExpanded: true,
                  value: para,
                  items: const [
                    DropdownMenuItem(value: 'ambos', child: Text('Para: todos')),
                    DropdownMenuItem(
                        value: 'personagem', child: Text('Para: personagens')),
                    DropdownMenuItem(
                        value: 'criatura', child: Text('Para: criaturas')),
                  ],
                  onChanged: (v) => setDialog(() => para = v!),
                ),
                if (atual == null && _moderador)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Global (todas as mesas)'),
                    value: global,
                    onChanged: (v) => setDialog(() => global = v),
                  ),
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

    final h = Habilidade(
      id: atual?.id,
      mesaId: atual != null ? atual.mesaId : (global ? null : widget.mesa.id),
      nome: nome.text.trim(),
      descricao: desc.text.trim(),
      custo: custo.text.trim(),
      cooldown: cooldown.text.trim(),
      para: para,
    );
    try {
      if (atual == null) {
        await HabilidadeService.instance.criar(h);
      } else {
        await HabilidadeService.instance.atualizar(h);
      }
      if (mounted) _recarregar();
    } catch (e) {
      if (mounted) _aviso('Erro: $e');
    }
  }

  Future<void> _excluir(Habilidade h) async {
    final ok = await confirmarExclusao(context, 'Excluir habilidade?',
        '"${h.nome}" sairá das fichas que a usam.',
        () => HabilidadeService.instance.excluir(h.id!));
    if (ok && mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: widget.gerencia
          ? FloatingActionButton(
              onPressed: () => _editar(),
              tooltip: 'Nova habilidade',
              child: const Icon(Icons.add),
            )
          : null,
      body: FutureBuilder<List<Habilidade>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Erro: ${snap.error}'));
          final lista = snap.data!;
          if (lista.isEmpty) {
            return const Center(child: Text('Nenhuma habilidade nesta mesa.'));
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, i) {
              final h = lista[i];
              return ListTile(
                title: Text(h.nome),
                subtitle: Text([
                  h.mesaId == null ? 'Global' : 'Da mesa',
                  if (h.custo.isNotEmpty) 'Custo ${h.custo}',
                  if (h.cooldown.isNotEmpty) 'CD ${h.cooldown}',
                  if (h.descricao.isNotEmpty) h.descricao,
                ].join(' · ')),
                onTap: _pode(h) ? () => _editar(h) : null,
                trailing: _pode(h)
                    ? IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _excluir(h))
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}