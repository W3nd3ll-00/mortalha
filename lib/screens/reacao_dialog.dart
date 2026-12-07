import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ataque.dart';
import '../models/constantes.dart';
import '../models/ficha.dart';
import '../models/rolagem.dart';
import '../services/ataque_service.dart';
import '../services/ficha_service.dart';
import 'dados_widget.dart';

/// Mostra o diálogo de reação por cima de QUALQUER tela.
Future<void> mostrarReacao(BuildContext context, Ataque ataque) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReacaoDialog(ataque: ataque),
    );

class ReacaoDialog extends StatefulWidget {
  final Ataque ataque;
  const ReacaoDialog({super.key, required this.ataque});

  @override
  State<ReacaoDialog> createState() => _ReacaoDialogState();
}

class _ReacaoDialogState extends State<ReacaoDialog> {
  Ficha? _f; // ficha que está sendo atacada
  String _fase =
      'carregando'; // carregando | escolha | esquiva | contra | dano | fim
  String? _erro, _msg;
  Rolagem? _r;
  bool _ocupado = false;
  Fonte? _fonte;
  String? _mod;
  bool _critico = false; // só no dano de um contra-ataque vencedor

  Ataque get _a => widget.ataque;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  String _txt(Object e) => e is PostgrestException ? e.message : '$e';

  Future<void> _carregar() async {
    try {
      final f = await FichaService.instance.buscar(_a.alvoId);
      if (mounted) {
        setState(() {
          _f = f;
          _fase = 'escolha';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = _txt(e);
          _fase = 'fim';
        });
      }
    }
  }

  Future<void> _executar(Future<void> Function() acao) async {
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await acao();
    } catch (e) {
      if (mounted) setState(() => _erro = _txt(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _rerrolar(int i) {
    if (_r!.rerrolar(i)) setState(() {});
  }

  // ---------- Esquivar ----------
  void _iniciarEsquiva() {
    final f = _f!;
    setState(() {
      _r = Rolagem(
        lados: 6,
        quantidade: 3,
        modificador: f.eq + f.bonusEq,
        nomeModificador: 'EQ',
        rerrolagensTotal: f.atributos['Destreza'] ?? 0,
      );
      _fase = 'esquiva';
    });
  }

  Future<void> _confirmarEsquiva() => _executar(() async {
    final r = _r!;
    final ok = await AtaqueService.instance.esquivar(
      _a.id,
      r.total,
      r.descricao,
    );
    if (!mounted) return;
    setState(() {
      _msg = ok
          ? 'Você esquivou! O dano foi evitado.'
          : 'A esquiva falhou (${r.total} contra ${_a.acerto}). O golpe te atinge.';
      _fase = 'fim';
    });
  });

  // ---------- Bloquear / receber ----------
  Future<void> _bloquear() => _executar(() async {
    final b = await AtaqueService.instance.bloquear(_a.id);
    if (!mounted) return;
    setState(() {
      _msg = 'Você bloqueou: -$b no dano recebido.';
      _fase = 'fim';
    });
  });

  Future<void> _receber() => _executar(() async {
    await AtaqueService.instance.semReacao(_a.id);
    if (!mounted) return;
    setState(() {
      _msg = 'Você recebeu o golpe.';
      _fase = 'fim';
    });
  });

  // ---------- Contra-atacar ----------
  void _rolarContra() {
    final f = _f!;
    final mod = _mod == null ? 0 : (f.modificadores[_mod] ?? 0);
    final attr = _mod == null ? null : atributoDoModificador[_mod];
    setState(() {
      _r = Rolagem(
        lados: 6,
        quantidade: 3,
        modificador: mod,
        nomeModificador: _mod,
        rerrolagensTotal: attr == null ? 0 : (f.atributos[attr] ?? 0),
      );
    });
  }

  Future<void> _confirmarContra() => _executar(() async {
    final r = _r!;
    final venceu = await AtaqueService.instance.contraAtacar(
      id: _a.id,
      itemId: _fonte!.itemId,
      magiaId: _fonte!.magiaId,
      total: r.total,
      dados: List<int>.from(r.dados),
      desc: r.descricao,
    );
    if (!mounted) return;
    setState(() {
      if (venceu) {
        _critico = r.dados.length == 3 && r.dados.every((d) => d == 6);
        _msg =
            'Seu contra-ataque venceu o acerto (${r.total} contra ${_a.acerto})!';
        _fase = 'dano';
      } else {
        _msg =
            'Você perdeu o contra-ataque (${r.total} contra ${_a.acerto}). '
            'O golpe original segue.';
        _fase = 'fim';
      }
    });
  });

  Future<void> _rolarDano() => _executar(() async {
    final d = _fonte!.rolarDano(critico: _critico);
    final ap = await AtaqueService.instance.dano(_a.id, d.total, d.descricao);
    if (!mounted) return;
    setState(() {
      _msg =
          'Dano rolado: ${d.descricao}. ${_a.atacanteNome} sofreu $ap de dano.';
      _fase = 'fim';
    });
  });

  // ---------- Telas do diálogo ----------
  Widget _botao(IconData icone, String texto, VoidCallback? aoTocar) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton.tonalIcon(
        onPressed: _ocupado ? null : aoTocar,
        icon: Icon(icone),
        label: Text(texto),
      ),
    ),
  );

  List<Widget> _conteudo() {
    final f = _f;
    switch (_fase) {
      case 'carregando':
        return [const Center(child: CircularProgressIndicator())];

      case 'escolha':
        return [
          Text(
            '${_a.atacanteNome} atacou ${_a.alvoNome}!\n'
            'Acerto do atacante: ${_a.acerto}',
          ),
          if (_a.acertoMaximo)
            const Text(
              'Acerto máximo (6-6-6)! Falhar na esquiva ou no '
              'contra-ataque resulta em CRÍTICO.',
            ),
          const SizedBox(height: 8),
          Text('Como ${"reagir"}?'.replaceAll(r'${"reagir"}', 'reagir')),
          
          _botao(
            Icons.directions_run,
            'Esquivar (3d6 + EQ ${f!.eq + f.bonusEq})',
            _iniciarEsquiva,
          ),
          _botao(
            Icons.shield,
            'Bloquear (-${2 * (f.atributos['Resistência'] ?? 0)} de dano)',
            _bloquear,
          ),
          _botao(
            Icons.sports_martial_arts,
            'Contra-atacar',
            () => setState(() => _fase = 'contra'),
          ),
          _botao(Icons.close, 'Receber o golpe', _receber),
        ];

      case 'esquiva':
        return [
          Text('Esquiva: precisa ultrapassar ${_a.acerto}.'),
          const SizedBox(height: 8),
          DadosRolados(rolagem: _r!, travado: _ocupado, aoRerrolar: _rerrolar),
          _botao(Icons.check, 'Confirmar esquiva', _confirmarEsquiva),
        ];

      case 'contra':
        final fontes = f!.fontes('dano');
        final fonteVal = fontes.contains(_fonte) ? _fonte : null;
        final travado = _r != null;
        return [
          Text('Seu contra-ataque precisa ultrapassar ${_a.acerto}.'),
          if (fontes.isEmpty)
            const Text('Esta ficha não tem arma nem magia de dano.'),
          DropdownButton<Fonte>(
            isExpanded: true,
            hint: const Text('Arma / magia'),
            value: fonteVal,
            items: [
              for (final x in fontes)
                DropdownMenuItem(
                  value: x,
                  child: Text('${x.nome} · ${x.dado} (${x.rotulo})'),
                ),
            ],
            onChanged: travado
                ? null
                : (v) => setState(() {
                    _fonte = v;
                    final padrao = v?.itemId != null ? 'Combate' : 'Arcanismo';
                    _mod = f.nomesModificadores.contains(padrao)
                        ? padrao
                        : null;
                  }),
          ),
          DropdownButton<String?>(
            isExpanded: true,
            value: _mod,
            hint: const Text('Modificador'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Nenhum'),
              ),
              for (final m in f.nomesModificadores)
                DropdownMenuItem<String?>(
                  value: m,
                  child: Text('$m (${f.modificadores[m] ?? 0})'),
                ),
            ],
            onChanged: travado ? null : (v) => setState(() => _mod = v),
          ),
          if (_r == null)
            _botao(
              Icons.casino,
              'Rolar contra-ataque (3d6)',
              _fonte == null ? null : _rolarContra,
            )
          else ...[
            const SizedBox(height: 8),
            DadosRolados(
              rolagem: _r!,
              travado: _ocupado,
              aoRerrolar: _rerrolar,
            ),
            _botao(Icons.check, 'Confirmar contra-ataque', _confirmarContra),
          ],
        ];

      case 'dano':
        return [
          Text(_msg ?? ''),
          if (_critico) const Text('ACERTO CRÍTICO!'),
          _botao(
            Icons.flash_on,
            'Rolar dano (${_critico ? 'crítico' : _fonte!.dado})',
            _rolarDano,
          ),
        ];

      default: // fim
        return [Text(_msg ?? 'Não foi possível carregar a ficha.')];
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Você foi atacado!'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._conteudo(),
              if (_erro != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _erro!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: _fase == 'fim'
          ? [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Fechar'),
              ),
            ]
          : null,
    );
  }
}
