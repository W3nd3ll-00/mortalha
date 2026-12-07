import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ataque.dart';
import '../models/constantes.dart';
import '../models/ficha.dart';
import 'avatar_ficha.dart';
import '../models/mesa.dart';
import '../models/rolagem.dart';
import '../services/ataque_service.dart';
import '../services/ficha_service.dart';
import '../services/mesa_service.dart';
import 'dados_widget.dart';

/// Dados da ficha: Teste (livre), Atacar (acerto, reação do alvo, dano) e Curar.
/// Toda rolagem é publicada sozinha no registro da mesa.
class RolagemScreen extends StatefulWidget {
  final Ficha ficha;
  const RolagemScreen({super.key, required this.ficha});

  @override
  State<RolagemScreen> createState() => _RolagemScreenState();
}

class _RolagemScreenState extends State<RolagemScreen> {
  String _modo = 'teste'; // 'teste' | 'atacar' | 'curar'

  int _lados = 6;
  int _qtd = 1;
  String? _attr;

  String? _mod;
  Fonte? _fonte;
  Alvo? _alvo;
  Rolagem? _r;
  bool _travada = false; // acerto confirmado: não re-rola mais
  bool? _acertou; // null = acerto ainda não confirmado
  bool _concluido = false;
  String? _resumo;
  bool _ocupado = false;

  Ataque? _ataque; // ataque em andamento (depois de passar da CA)
  StreamSubscription<Ataque?>? _sub;

  Ficha get _f => widget.ficha;
  bool get _temMesa => _f.id != null && _f.mesaId != null;
  bool get _ataqueModo => _modo == 'atacar';

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _aviso(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  String _erroDe(Object e) => e is PostgrestException ? e.message : '$e';

  Future<void> _log(String texto) async {
    if (!_temMesa) return;
    try {
      await MesaService.instance.registrarRolagem(
        _f.mesaId!,
        '${_f.nome}: $texto',
      );
    } catch (e) {
      if (mounted) _aviso('Não consegui publicar na mesa: ${_erroDe(e)}');
    }
  }

  void _limparRolagem() {
    _sub?.cancel();
    _sub = null;
    _ataque = null;
    _r = null;
    _travada = false;
    _acertou = null;
    _concluido = false;
    _resumo = null;
  }

  void _trocarModo(String m) => setState(() {
    _modo = m;
    _fonte = null;
    _mod = null;
    _attr = null;
    _limparRolagem();

    if (m == 'atacar' && _alvo?.id == _f.id) _alvo = null;
  });

  void _escolherFonte(Fonte? f) => setState(() {
    _fonte = f;
    _limparRolagem();
    if (f != null && _ataqueModo) {
      final padrao = f.itemId != null ? 'Combate' : 'Arcanismo';
      _mod = _f.nomesModificadores.contains(padrao) ? padrao : null;
    }
  });

  Future<void> _escolherAlvo() async {
    final a = await showModalBottomSheet<Alvo>(
      context: context,
      builder: (_) => _SeletorAlvo(
        mesaId: _f.mesaId!,
        excluirId: _ataqueModo ? _f.id : null,
      ),
    );
    if (a != null) setState(() => _alvo = a);
  }

  Future<void> _atualizarFicha() async {
    try {
      final n = await FichaService.instance.buscar(_f.id!);
      _f.itens = n.itens;
      _f.magias = n.magias;
      _f.efeitos = n.efeitos;
      _f.arc = n.arc;
      _f.pv = n.pv;
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _rerrolar(int i) {
    final r = _r!;
    final antes = r.dados[i];
    if (!r.rerrolar(i)) return;
    setState(() {});
    _log(
      're-rolou o dado ${i + 1} ($antes → ${r.dados[i]}). Novo total: ${r.total}',
    );
  }

  // ---------- Teste (rolagem livre) ----------
  void _rolarTeste() {
    final mod = _mod == null ? 0 : (_f.modificadores[_mod] ?? 0);
    final rr = _attr == null ? 0 : (_f.atributos[_attr] ?? 0);
    final r = Rolagem(
      lados: _lados,
      quantidade: _qtd,
      modificador: mod,
      nomeModificador: _mod,
      rerrolagensTotal: rr,
    );
    setState(() {
      _limparRolagem();
      _r = r;
    });
    _log('rolou ${r.descricao}');
  }

  // ---------- Ataque ----------
  void _rolarAcerto() {
    final mod = _mod == null ? 0 : (_f.modificadores[_mod] ?? 0);
    final attr = _mod == null ? null : atributoDoModificador[_mod];
    final r = Rolagem(
      lados: 6,
      quantidade: 3,
      modificador: mod,
      nomeModificador: _mod,
      rerrolagensTotal: attr == null ? 0 : (_f.atributos[attr] ?? 0),
    );
    setState(() {
      _limparRolagem();
      _r = r;
    });
    _log('ACERTO com ${_fonte!.nome} em ${_alvo!.nome}: ${r.descricao}');
  }

  Future<void> _confirmarAcerto() async {
    setState(() => _ocupado = true);
    try {
      final res = await MesaService.instance.ataqueAcerto(
        origemId: _f.id!,
        alvoId: _alvo!.id,
        itemId: _fonte!.itemId,
        magiaId: _fonte!.magiaId,
        total: _r!.total,
        dados: List<int>.from(_r!.dados),
        detalhe: _r!.descricao,
      );
      if (!mounted) return;
      setState(() {
        _travada = true;
        _acertou = res.acertou;
        if (!res.acertou) {
          _concluido = true;
          _resumo = 'O ataque errou a CA do alvo.';
        }
      });
      if (res.acertou && res.ataqueId != null) _acompanhar(res.ataqueId!);
      await _atualizarFicha(); // PA, ARC e itens já foram gastos
    } catch (e) {
      if (mounted) _aviso(_erroDe(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  /// Acompanha o ataque em tempo real: o alvo reage na tela dele.
  void _acompanhar(String id) {
    _sub?.cancel();
    _sub = AtaqueService.instance.acompanhar(id).listen((a) {
      if (!mounted || a == null) return;
      setState(() {
        _ataque = a;
        if (a.terminou) {
          _concluido = true;
          _resumo = a.resumo.isEmpty ? 'Ataque encerrado.' : a.resumo;
        }
      });
      if (a.terminou) _atualizarFicha();
    });
  }

  Future<void> _rolarDano() async {
    final a = _ataque!;
    final d = _fonte!.rolarDano(critico: a.critico);
    setState(() => _ocupado = true);
    try {
      // O resultado chega pelo acompanhamento em tempo real.
      await AtaqueService.instance.dano(a.id, d.total, d.descricao);
    } catch (e) {
      if (mounted) _aviso(_erroDe(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _cancelarAtaque() async {
    try {
      await AtaqueService.instance.cancelar(_ataque!.id);
    } catch (e) {
      if (mounted) _aviso(_erroDe(e));
    }
  }

  // ---------- Cura ----------
  Future<void> _curar() async {
    final f = _fonte!;
    final d = f.rolarDano(); // mesmo dado (sem crítico)
    setState(() => _ocupado = true);
    try {
      final ap = await MesaService.instance.aplicarCura(
        origemId: _f.id!,
        alvoId: _alvo!.id,
        itemId: f.itemId,
        magiaId: f.magiaId,
        total: d.total,
        detalhe: d.descricao,
      );
      if (mounted) {
        setState(() {
          _concluido = true;
          _resumo = '${_alvo!.nome} recuperou $ap PV (${d.descricao}).';
        });
      }
      await _atualizarFicha();
    } catch (e) {
      if (mounted) _aviso(_erroDe(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _novaAcao() {
    setState(() {
      _limparRolagem();
      if (!_f.fontes(_ataqueModo ? 'dano' : 'cura').contains(_fonte)) {
        _fonte = null; // a poção pode ter sido gasta
      }
    });
  }

  // ---------- Peças da tela ----------
  Widget _dropdown<T>({
    required String rotulo,
    required T? valor,
    required List<DropdownMenuItem<T?>> itens,
    required ValueChanged<T?>? aoMudar,
  }) => InputDecorator(
    decoration: InputDecoration(
      labelText: rotulo,
      border: const OutlineInputBorder(),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T?>(
        isExpanded: true,
        isDense: true,
        value: valor,
        items: itens,
        onChanged: aoMudar,
      ),
    ),
  );

  Widget _dropdownModificador({
    required bool travado,
    bool puxaAtributo = true,
  }) => _dropdown<String>(
    rotulo: 'Modificador',
    valor: _mod,
    itens: [
      const DropdownMenuItem<String?>(value: null, child: Text('Nenhum')),
      for (final m in _f.nomesModificadores)
        DropdownMenuItem<String?>(
          value: m,
          child: Text('$m (${_f.modificadores[m] ?? 0})'),
        ),
    ],
    aoMudar: travado
        ? null
        : (v) => setState(() {
            _mod = v;
            if (puxaAtributo && v != null) _attr = atributoDoModificador[v];
          }),
  );

  List<Widget> _resultadoRolagem() => [
    const Divider(height: 32),
    DadosRolados(
      rolagem: _r!,
      travado: _travada || _ocupado,
      aoRerrolar: _rerrolar,
    ),
  ];

  List<Widget> _secaoTeste() => [
    const Text('Tipo de dado'),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        for (final l in ladosDeDado)
          ChoiceChip(
            label: Text('d$l'),
            selected: _lados == l,
            onSelected: (_) => setState(() => _lados = l),
          ),
      ],
    ),
    const SizedBox(height: 16),
    Row(
      children: [
        const Text('Quantidade'),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: _qtd > 1 ? () => setState(() => _qtd--) : null,
        ),
        Text('$_qtd', style: Theme.of(context).textTheme.titleLarge),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: _qtd < 20 ? () => setState(() => _qtd++) : null,
        ),
      ],
    ),
    const SizedBox(height: 16),
    _dropdownModificador(travado: false),
    const SizedBox(height: 12),
    _dropdown<String>(
      rotulo: 'Atributo (define as re-rolagens)',
      valor: _attr,
      itens: [
        const DropdownMenuItem<String?>(value: null, child: Text('Nenhum')),
        for (final a in _f.atributos.keys)
          DropdownMenuItem<String?>(
            value: a,
            child: Text('$a (${_f.atributos[a]})'),
          ),
      ],
      aoMudar: (v) => setState(() => _attr = v),
    ),
    const SizedBox(height: 20),
    SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _ocupado ? null : _rolarTeste,
        icon: const Icon(Icons.casino),
        label: Text(_r == null ? 'Rolar' : 'Rolar de novo'),
      ),
    ),
    if (_r != null) ..._resultadoRolagem(),
  ];

  List<Widget> _secaoAcao() {
    final fontes = _f.fontes(_ataqueModo ? 'dano' : 'cura');
    final fonteVal = fontes.contains(_fonte) ? _fonte : null;
    final emAndamento = _r != null && !_concluido;
    final pronto = _temMesa && fonteVal != null && _alvo != null;

    if (!_temMesa) {
      return [
        const Text(
          'Salve a ficha e vincule-a a uma mesa para agir sobre alvos.',
        ),
      ];
    }
    return [
      if (fontes.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            _ataqueModo
                ? 'Esta ficha não tem arma nem magia de dano. Adicione na ficha '
                      '(Inventário / Magias → Adicionar → Novo).'
                : 'Esta ficha não tem poção nem magia de cura.',
          ),
        ),
      _dropdown<Fonte>(
        rotulo: _ataqueModo ? 'Arma / magia' : 'Poção / magia',
        valor: fonteVal,
        itens: [
          for (final f in fontes)
            DropdownMenuItem<Fonte?>(
              value: f,
              child: Text(
                '${f.nome} · ${f.dado} · ${f.custoPa} PA'
                '${f.custoArc > 0 ? ' · ${f.custoArc} ARC' : ''} (${f.rotulo})',
              ),
            ),
        ],
        aoMudar: emAndamento ? null : _escolherFonte,
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: emAndamento ? null : _escolherAlvo,
          icon: const Icon(Icons.gps_fixed),
          label: Text(_alvo == null ? 'Alvo' : 'Alvo: ${_alvo!.nome}'),
        ),
      ),
      if (_ataqueModo) ...[
        const SizedBox(height: 12),
        _dropdownModificador(travado: emAndamento, puxaAtributo: false),
        if (_mod != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Re-rolagens vêm de ${atributoDoModificador[_mod]} '
              '(${_f.atributos[atributoDoModificador[_mod]] ?? 0}).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
      const SizedBox(height: 16),
      ..._ataqueModo ? _fluxoAtaque(pronto) : _fluxoCura(pronto),
    ];
  }

  String _textoReacao(Ataque a) {
    final alvo = a.alvoNome;
    return switch (a.reacao) {
      'esquivar' => '$alvo tentou esquivar e falhou.',
      'bloquear' => '$alvo bloqueou (-${a.bloqueio} no dano).',
      'contra' => 'O contra-ataque de $alvo falhou.',
      _ => '$alvo recebeu o golpe.',
    };
  }

  List<Widget> _painelAtaque() {
    final a = _ataque;
    final alvo = _alvo!.nome;
    final estilo = Theme.of(context).textTheme.titleMedium;

    if (a == null || a.status == 'aguardando') {
      return [
        Text('ACERTOU a CA! Aguardando a reação de $alvo...', style: estilo),
        const SizedBox(height: 8),
        const LinearProgressIndicator(),
        TextButton(
          onPressed: a == null ? null : _cancelarAtaque,
          child: const Text('Cancelar ataque'),
        ),
      ];
    }
    // status 'dano'
    if (a.quemDana == _f.id) {
      return [
        Text(_textoReacao(a), style: estilo),
        if (a.critico)
          Text(
            'ACERTO CRÍTICO!',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _ocupado ? null : _rolarDano,
          icon: const Icon(Icons.flash_on),
          label: Text(
            'Rolar dano (${a.critico ? 'crítico' : _fonte?.dado ?? ''})',
          ),
        ),
        TextButton(
          onPressed: _cancelarAtaque,
          child: const Text('Cancelar ataque'),
        ),
      ];
    }
    return [
      Text(
        'O contra-ataque de $alvo venceu! Ele vai rolar o dano.',
        style: estilo,
      ),
      const SizedBox(height: 8),
      const LinearProgressIndicator(),
      TextButton(
        onPressed: _cancelarAtaque,
        child: const Text('Cancelar ataque'),
      ),
    ];
  }

  List<Widget> _fluxoAtaque(bool pronto) {
    if (_r == null) {
      return [
        FilledButton.icon(
          onPressed: (pronto && !_ocupado) ? _rolarAcerto : null,
          icon: const Icon(Icons.casino),
          label: Text('Rolar acerto (3d6${_mod == null ? '' : ' + $_mod'})'),
        ),
      ];
    }
    return [
      ..._resultadoRolagem(),
      const SizedBox(height: 12),
      if (_acertou == null)
        FilledButton.icon(
          onPressed: _ocupado ? null : _confirmarAcerto,
          icon: const Icon(Icons.check),
          label: const Text('Confirmar acerto'),
        )
      else if (_acertou == false) ...[
        Text(
          'ERROU!',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: Theme.of(context).colorScheme.error),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _novaAcao, child: const Text('Novo ataque')),
      ] else if (!_concluido)
        ..._painelAtaque()
      else ...[
        Text(_resumo ?? '', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _novaAcao, child: const Text('Novo ataque')),
      ],
    ];
  }

  List<Widget> _fluxoCura(bool pronto) {
    if (!_concluido) {
      return [
        FilledButton.icon(
          onPressed: (pronto && !_ocupado) ? _curar : null,
          icon: const Icon(Icons.favorite),
          label: Text('Rolar cura (${_fonte?.dado ?? '...'})'),
        ),
      ];
    }
    return [
      Text(_resumo ?? '', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: _novaAcao, child: const Text('Nova cura')),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Dados · ${_f.nome}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'teste',
                      label: Text('Teste'),
                      icon: Icon(Icons.casino),
                    ),
                    ButtonSegment(
                      value: 'atacar',
                      label: Text('Atacar'),
                      icon: Icon(Icons.flash_on),
                    ),
                    ButtonSegment(
                      value: 'curar',
                      label: Text('Curar'),
                      icon: Icon(Icons.favorite),
                    ),
                  ],
                  selected: {_modo},
                  onSelectionChanged: (s) => _trocarModo(s.first),
                ),
                const SizedBox(height: 16),
                if (_modo == 'teste' && !_temMesa)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Ficha sem mesa (ou não salva): a rolagem não será publicada.',
                    ),
                  ),
                ...(_modo == 'teste' ? _secaoTeste() : _secaoAcao()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Folha de baixo com os alvos possíveis da mesa.
/// Folha de baixo com os alvos possíveis da mesa.
class _SeletorAlvo extends StatelessWidget {
  final String mesaId;
  final String? excluirId;

  const _SeletorAlvo({required this.mesaId, this.excluirId});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<Alvo>>(
        future: MesaService.instance.listarAlvos(mesaId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 160,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Erro: ${snap.error}'),
            );
          }
          return ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('Escolha o alvo')),
              for (final a in snap.data!.where((x) => x.id != excluirId))
                ListTile(
                  leading: AvatarFicha(
                    url: a.imagemUrl,
                    criatura: a.tipo == 'criatura',
                  ),
                  title: Text(a.nome),
                  subtitle: a.pv == null ? null : Text('PV ${a.pv}'),
                  onTap: () => Navigator.pop(context, a),
                ),
            ],
          );
        },
      ),
    );
  }
}
