
import 'dart:async';

import 'package:flutter/material.dart';

import '../models/ataque.dart';
import '../models/ficha.dart';
import '../models/tempo.dart';
import '../services/app_state.dart';
import '../services/ataque_service.dart';
import '../services/combate_service.dart';
import '../services/ficha_service.dart';
import 'lista_fichas.dart';
import 'mesas_tab.dart';
import 'reacao_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _aba = 0;

  StreamSubscription<List<Ataque>>? _sub;
  StreamSubscription<List<Combate>>? _subCombate;

  final Set<String> _abertos = {};
  final Map<String, String> _avisos = {};

  @override
  void initState() {
    super.initState();

    // Escuta ataques contra fichas SUAS, esteja você em qual tela estiver.
    _sub = AtaqueService.instance.pendentesParaMim().listen(_aoReceber);

    // Escuta alterações nos combates ativos.
    _subCombate = CombateService.instance.ativos().listen(_aoMudarCombate);
  }

  void _aoReceber(List<Ataque> lista) {
    for (final a in lista) {
      if (_abertos.add(a.id) && mounted) {
        mostrarReacao(context, a);
      }
    }
  }

  void _aoMudarCombate(List<Combate> lista) {
    for (final c in lista) {
      final marca = c.avisoEm ?? '';
      final antes = _avisos[c.id];

      _avisos[c.id] = marca;

      if (antes == null) continue; // Primeira leitura: não repete avisos antigos.

      if (marca != antes && c.aviso.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(c.aviso),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _subCombate?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = AppState.instance.usuarioLogado!;
    final servico = FichaService.instance;

    final paginas = <Widget>[
      ListaFichas(
        carregar: servico.listarMeusPersonagens,
        tipoNovo: TipoFicha.personagem,
        mostrarMesa: true,
      ),
      const MesasTab(),
      if (usuario.isModerador)
        ListaFichas(
          carregar: servico.listarTodas,
          mostrarDono: true,
          mostrarMesa: true,
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mortalha RPG'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () => AppState.instance.sair(),
          ),
        ],
      ),
      body: paginas[_aba],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.person),
            label: 'Personagens',
          ),
          const NavigationDestination(
            icon: Icon(Icons.groups),
            label: 'Mesas',
          ),
          if (usuario.isModerador)
            const NavigationDestination(
              icon: Icon(Icons.admin_panel_settings),
              label: 'Sistema',
            ),
        ],
      ),
    );
  }
}
