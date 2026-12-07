import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/mesa.dart';
import '../services/mesa_service.dart';
import 'mesa_screen.dart';

/// Aba "Mesas": minhas mesas, criar uma nova ou entrar com código.
class MesasTab extends StatefulWidget {
  const MesasTab({super.key});

  @override
  State<MesasTab> createState() => _MesasTabState();
}

class _MesasTabState extends State<MesasTab> {
  late Future<List<Mesa>> _futuro = MesaService.instance.listar();

  void _recarregar() {
    setState(() {
      _futuro = MesaService.instance.listar();
    });
  }

  void _aviso(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<String?> _pedirTexto(String titulo, String rotulo) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(labelText: rotulo),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, c.text.trim()),
              child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _novaOuEntrar() async {
    final escolha = await showDialog<String>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Mesas'),
        children: [
          SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'criar'),
              child: const Text('Criar mesa (você será o mestre)')),
          SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'entrar'),
              child: const Text('Entrar com código')),
        ],
      ),
    );
    if (escolha == null) return;

    try {
      if (escolha == 'criar') {
        final nome = await _pedirTexto('Nova mesa', 'Nome da mesa');
        if (nome == null || nome.isEmpty) return;
        await MesaService.instance.criar(nome);
      } else {
        final codigo = await _pedirTexto('Entrar na mesa', 'Código de convite');
        if (codigo == null || codigo.isEmpty) return;
        await MesaService.instance.entrarPorCodigo(codigo);
      }
      _recarregar();
    } on PostgrestException catch (e) {
      if (mounted) _aviso(e.message);
    } catch (e) {
      if (mounted) _aviso('Erro: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _novaOuEntrar,
        tooltip: 'Criar ou entrar',
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Mesa>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Erro: ${snap.error}'));
          }
          final mesas = snap.data!;
          if (mesas.isEmpty) {
            return const Center(
                child: Text('Você não está em nenhuma mesa.\nCrie uma ou entre com um código.',
                    textAlign: TextAlign.center));
          }
          return ListView.builder(
            itemCount: mesas.length,
            itemBuilder: (context, i) {
              final m = mesas[i];
              final papel = m.souMestre
                  ? 'Mestre'
                  : (m.meuPapel == null ? 'Moderador' : 'Jogador');
              return ListTile(
                leading: const Icon(Icons.groups),
                title: Text(m.nome),
                subtitle: Text('$papel · ${m.membros.length} membros'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => MesaScreen(mesaId: m.id)),
                  );
                  if (mounted) _recarregar();
                },
              );
            },
          );
        },
      ),
    );
  }
}