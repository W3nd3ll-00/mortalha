import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/ficha.dart';
import '../models/mesa.dart';
import '../services/app_state.dart';
import '../services/ficha_service.dart';
import '../services/mesa_service.dart';
import 'lista_fichas.dart';
import 'combate_tab.dart';
import 'habilidades_tab.dart';

/// Detalhe da mesa: Registro (tempo real), Membros e Fichas.
class MesaScreen extends StatefulWidget {
  final String mesaId;
  const MesaScreen({super.key, required this.mesaId});

  @override
  State<MesaScreen> createState() => _MesaScreenState();
}

class _MesaScreenState extends State<MesaScreen> {
  late Future<Mesa> _futuro = MesaService.instance.buscar(widget.mesaId);

  void _recarregar() {
    setState(() {
      _futuro = MesaService.instance.buscar(widget.mesaId);
    });
  }

  void _aviso(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _sairOuApagar(Mesa mesa, bool gerencia) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(gerencia ? 'Excluir mesa?' : 'Sair da mesa?'),
        content: Text(
          gerencia
              ? 'A mesa e as criaturas dela serão apagadas. Os personagens dos jogadores ficam "sem mesa".'
              : 'Seus personagens ficarão "sem mesa".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (gerencia) {
        await MesaService.instance.excluir(mesa.id);
      } else {
        await MesaService.instance.sair(mesa.id);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _aviso('Erro: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Mesa>(
      future: _futuro,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text('Erro: ${snap.error}')),
          );
        }
        final mesa = snap.data!;
        final moderador = AppState.instance.usuarioLogado!.isModerador;
        final gerencia = mesa.souMestre || moderador;

        return DefaultTabController(
          length: 5,
          child: Scaffold(
            appBar: AppBar(
              title: Text(mesa.nome),
              actions: [
                IconButton(
                  icon: Icon(gerencia ? Icons.delete : Icons.exit_to_app),
                  tooltip: gerencia ? 'Excluir mesa' : 'Sair da mesa',
                  onPressed: () => _sairOuApagar(mesa, gerencia),
                ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Registro'),
                  Tab(text: 'Membros'),
                  Tab(text: 'Fichas'),
                  Tab(text: 'Combate'),
                  Tab(text: 'Habilidades'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _RegistroTab(mesaId: mesa.id),
                _MembrosTab(
                  mesa: mesa,
                  gerencia: gerencia,
                  aoMudar: _recarregar,
                ),
                ListaFichas(
                  carregar: () => FichaService.instance.listarDaMesa(mesa.id),
                  // Só quem gerencia cria criaturas (na mesa aberta)
                  tipoNovo: gerencia ? TipoFicha.criatura : null,
                  mesaId: mesa.id,
                  mostrarDono: true,
                ),
                CombateTab(mesa: mesa, gerencia: gerencia),
                HabilidadesTab(mesa: mesa, gerencia: gerencia),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Registro em tempo real: o StreamBuilder se atualiza sozinho.
class _RegistroTab extends StatelessWidget {
  final String mesaId;
  const _RegistroTab({required this.mesaId});

  IconData _icone(String acao) => switch (acao) {
    'dano' => Icons.flash_on,
    'cura' => Icons.favorite,
    'acerto' => Icons.gps_fixed,
    'sistema' => Icons.flag,
    _ => Icons.casino,
  };

  String _hora(String iso) {
    final t = DateTime.parse(iso).toLocal();
    return '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: MesaService.instance.registroDaMesa(mesaId),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Erro: ${snap.error}'));
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final linhas = snap.data!;
        if (linhas.isEmpty) {
          return const Center(
            child: Text('Nada aconteceu ainda. Role os dados numa ficha!'),
          );
        }
        return ListView.builder(
          itemCount: linhas.length,
          itemBuilder: (context, i) {
            final l = linhas[i];
            return ListTile(
              leading: Icon(_icone(l['acao'])),
              title: Text(l['texto']),
              subtitle: Text('${l['autor_nome']} · ${_hora(l['criado_em'])}'),
            );
          },
        );
      },
    );
  }
}

class _MembrosTab extends StatelessWidget {
  final Mesa mesa;
  final bool gerencia;
  final VoidCallback aoMudar;

  const _MembrosTab({
    required this.mesa,
    required this.gerencia,
    required this.aoMudar,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.vpn_key),
          title: Text('Código de convite: ${mesa.codigo}'),
          subtitle: const Text('Passe aos jogadores para entrarem na mesa'),
          trailing: IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copiar',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: mesa.codigo));
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Código copiado.')));
            },
          ),
        ),
        const Divider(),
        for (final m in mesa.membros)
          ListTile(
            leading: Icon(m.papel == 'mestre' ? Icons.star : Icons.person),
            title: Text(m.nome),
            subtitle: Text(m.papel == 'mestre' ? 'Mestre' : 'Jogador'),
            trailing: (gerencia && m.papel != 'mestre')
                ? IconButton(
                    icon: const Icon(Icons.person_remove),
                    tooltip: 'Remover da mesa',
                    onPressed: () async {
                      await MesaService.instance.removerMembro(
                        mesa.id,
                        m.usuarioId,
                      );
                      aoMudar();
                    },
                  )
                : null,
          ),
      ],
    );
  }
}
