import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/imagem_service.dart';

import '../models/ficha.dart';
import '../models/habilidade.dart';
import '../models/item.dart';
import '../models/magia.dart';
import '../models/mesa.dart';
import '../services/catalogo_service.dart';
import '../services/ficha_service.dart';
import '../services/mesa_service.dart';
import 'rolagem_screen.dart';
import 'selecao_screen.dart';
import 'dialogos.dart';

/// Passe "ficha" para EDITAR, ou "tipoNovo" para CRIAR
/// (criatura nova precisa também de "mesaId").
class FichaScreen extends StatefulWidget {
  final Ficha? ficha;
  final TipoFicha? tipoNovo;
  final String? mesaId;

  const FichaScreen({super.key, this.ficha, this.tipoNovo, this.mesaId})
    : assert(ficha != null || tipoNovo != null);

  @override
  State<FichaScreen> createState() => _FichaScreenState();
}

class _FichaScreenState extends State<FichaScreen> {
  final _formKey = GlobalKey<FormState>();

  late Ficha _f =
      widget.ficha ??
      Ficha(nome: '', tipo: widget.tipoNovo!, mesaId: widget.mesaId);

  late final _nome = TextEditingController(text: _f.nome);
  late final _classe = TextEditingController(text: _f.classe);
  late final _idade = TextEditingController(text: _f.idade?.toString() ?? '');
  late final _punicao = TextEditingController(text: _f.punicao);
  late final _pv = TextEditingController(text: '${_f.pv}');
  late final _arc = TextEditingController(text: '${_f.arc}');
  late final _pvMax = TextEditingController(text: '${_f.pvMax}');
  late final _arcMax = TextEditingController(text: '${_f.arcMax}');
  // Os campos mostram o TOTAL (base + armaduras equipadas)
  late final _pa = TextEditingController(text: '${_f.pa}');
  late final _mt = TextEditingController(text: '${_f.mt + _f.bonusMt}');
  late final _eq = TextEditingController(text: '${_f.eq + _f.bonusEq}');
  late final _ca = TextEditingController(text: '${_f.ca + _f.bonusCa}');
  late final _fraquezas = TextEditingController(text: _f.fraquezas);
  late final _resistencias = TextEditingController(text: _f.resistencias);
  late final _anotacoes = TextEditingController(text: _f.anotacoes);

  final Map<String, TextEditingController> _ctrls = {};

  TextEditingController _ctrl(String chave, int valor) {
    return _ctrls.putIfAbsent(
      chave,
      () => TextEditingController(text: valor.toString()),
    );
  }

  List<Mesa> _mesas = [];
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregarMesas();
  }

  Future<void> _carregarMesas() async {
    try {
      final m = await MesaService.instance.listar();
      if (mounted) setState(() => _mesas = m);
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in [
      _nome,
      _classe,
      _idade,
      _punicao,
      _pv,
      _arc,
      _pvMax,
      _arcMax,
      _pa,
      _mt,
      _eq,
      _ca,
      _fraquezas,
      _resistencias,
      _anotacoes,
      ..._ctrls.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int _int(String t) => int.tryParse(t.trim()) ?? 0;

  /// Base = total digitado - bônus das armaduras (nunca abaixo de 0).
  int _base(TextEditingController c, int bonus) {
    final v = _int(c.text) - bonus;
    return v < 0 ? 0 : v;
  }

  /// Zerou ou digitou menos que a armadura? Volta para a soma das armaduras.
  void _mostrarTotais() {
    _ca.text = '${_base(_ca, _f.bonusCa) + _f.bonusCa}';
    _eq.text = '${_base(_eq, _f.bonusEq) + _f.bonusEq}';
    _mt.text = '${_base(_mt, _f.bonusMt) + _f.bonusMt}';
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  String _mensagemDe(Object e) {
    if (e is FichaException) return e.mensagem;
    if (e is PostgrestException) return e.message;
    return 'Erro inesperado: $e';
  }

  void _lerCampos() {
    _f.nome = _nome.text.trim();
    _f.classe = _classe.text.trim();
    _f.idade = _f.temInventario ? int.tryParse(_idade.text.trim()) : null;
    _f.punicao = _punicao.text.trim();
    _f.pv = _int(_pv.text);
    _f.arc = _int(_arc.text);
    _f.pvMax = _int(_pvMax.text);
    _f.arcMax = _int(_arcMax.text);
    if (_f.id == null) {
      // ficha nova: se não definiu o máximo, ele começa igual ao atual
      if (_f.pvMax == 0) _f.pvMax = _f.pv;
      if (_f.arcMax == 0) _f.arcMax = _f.arc;
    }
    if (_f.pvMax > 0 && _f.pv > _f.pvMax) _f.pv = _f.pvMax;
    if (_f.arcMax > 0 && _f.arc > _f.arcMax) _f.arc = _f.arcMax;
    _pv.text = '${_f.pv}';
    _arc.text = '${_f.arc}';
    _f.pa = _int(_pa.text);
    _f.mt = _base(_mt, _f.bonusMt); // grava só a base
    _f.eq = _base(_eq, _f.bonusEq);
    _f.ca = _base(_ca, _f.bonusCa);
    _f.fraquezas = _fraquezas.text.trim();
    _f.resistencias = _resistencias.text.trim();
    _f.anotacoes = _anotacoes.text.trim();

    for (final k in _f.atributos.keys.toList()) {
      _f.atributos[k] = _int(_ctrl('a:$k', _f.atributos[k]!).text);
    }
    for (final n in _f.nomesModificadores) {
      _f.modificadores[n] = _int(_ctrl('m:$n', _f.modificadores[n] ?? 0).text);
    }
  }

  // ---------- Ações ----------

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_f.tipo == TipoFicha.criatura && _f.mesaId == null) {
      _aviso('Criaturas precisam de uma mesa.');
      return;
    }
    setState(() => _salvando = true);
    try {
      _lerCampos();
      if (_f.id == null) {
        _f = await FichaService.instance.criar(_f);
        if (mounted) {
          _aviso('Ficha criada! Já dá para adicionar itens e magias.');
        }
      } else {
        await FichaService.instance.atualizar(_f);
        if (mounted) _aviso('Ficha salva.');
      }
      if (mounted) setState(_mostrarTotais);
    } catch (e) {
      if (mounted) _aviso(_mensagemDe(e));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _mudarRacional(bool novo) async {
    if (_f.id == null) {
      setState(() => _f.racional = novo);
      return;
    }
    try {
      await FichaService.instance.alterarRacionalidade(_f.id!, novo);
      if (mounted) setState(() => _f.racional = novo);
    } catch (e) {
      if (mounted) _aviso(_mensagemDe(e));
    }
  }

  Future<void> _excluir() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir ficha?'),
        content: Text('"${_f.nome}" será apagada para sempre.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmou != true) return;
    try {
      await FichaService.instance.excluir(_f.id!);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _aviso(_mensagemDe(e));
    }
  }

  Future<void> _abrirDados() async {
    _lerCampos();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RolagemScreen(ficha: _f)),
    );
    // Combate pode ter mexido em PV/ARC: atualiza os campos.
    if (mounted) {
      setState(() {
        _pv.text = '${_f.pv}';
        _arc.text = '${_f.arc}';
      });
    }
  }

  // ---------- Listas (itens, magias, habilidades, efeitos) ----------

  Future<void> _executar(Future<void> Function() acao) async {
    try {
      await acao();
    } catch (e) {
      if (mounted) _aviso(_mensagemDe(e));
    }
  }

    Future<void> _recarregarListas() async {
    final nova = await FichaService.instance.buscar(_f.id!);
    if (!mounted) return;
    final bCa = _base(_ca, _f.bonusCa);
    final bEq = _base(_eq, _f.bonusEq);
    final bMt = _base(_mt, _f.bonusMt);
    setState(() {
      _f.itens = nova.itens;
      _f.magias = nova.magias;
      _f.habilidades = nova.habilidades;
      _f.efeitos = nova.efeitos;
      _ca.text = '${bCa + _f.bonusCa}';
      _eq.text = '${bEq + _f.bonusEq}';
      _mt.text = '${bMt + _f.bonusMt}';
    });
  }

  Future<void> _adicionarItem() async {
    final item = await Navigator.push<Item>(
      context,
      MaterialPageRoute(
        builder: (_) => SelecaoScreen<Item>(
          titulo: 'Itens',
          carregar: ItemService.instance.listarMeus,
          tituloDe: (i) => i.nome,
          subtituloDe: (i) => i.resumo,
          leadingDe: (i) => Icon(iconeCategoria(i.categoria)),
          vazio: 'Você ainda não tem itens. Toque em "Novo item".',
          rotuloNovo: 'Novo item',
          criar: () => dialogoItem(context),
          editar: (i) async => await dialogoItem(context, i) != null,
          excluir: (i) => confirmarExclusao(
            context,
            'Excluir item?',
            '"${i.nome}" também sairá das fichas que o usam.',
            () => ItemService.instance.excluir(i.id!),
          ),
        ),
      ),
    );
    await _executar(_recarregarListas);
    if (item == null) return;

    final atual = _f.itens
        .where((x) => x.item.id == item.id)
        .fold<int>(0, (a, x) => a + x.quantidade);

    await _executar(() async {
      await FichaService.instance.definirItem(
        fichaId: _f.id!,
        itemId: item.id!,
        quantidade: atual + 1,
      );
      await _recarregarListas();
    });
  }

  Future<void> _mudarQuantidade(ItemDaFicha i, int nova) => _executar(() async {
    if (nova < 1) {
      await FichaService.instance.removerItem(_f.id!, i.item.id!);
    } else {
      await FichaService.instance.definirItem(
        fichaId: _f.id!,
        itemId: i.item.id!,
        quantidade: nova,
      );
    }
    await _recarregarListas();
  });

  Future<void> _equipar(ItemDaFicha i, bool equipado) => _executar(() async {
    await FichaService.instance.definirEquipado(_f.id!, i.item.id!, equipado);
    await _recarregarListas();
  });

  Future<void> _adicionarMagia() async {
    final m = await Navigator.push<Magia>(
      context,
      MaterialPageRoute(
        builder: (_) => SelecaoScreen<Magia>(
          titulo: 'Magias',
          carregar: MagiaService.instance.listarMinhas,
          tituloDe: (m) => m.nome,
          subtituloDe: (m) => m.resumo,
          leadingDe: (m) => const Icon(Icons.auto_awesome),
          vazio: 'Você ainda não tem magias. Toque em "Nova magia".',
          rotuloNovo: 'Nova magia',
          criar: () => dialogoMagia(context),
          editar: (m) async => await dialogoMagia(context, m) != null,
          excluir: (m) => confirmarExclusao(
            context,
            'Excluir magia?',
            '"${m.nome}" também sairá das fichas que a conhecem.',
            () => MagiaService.instance.excluir(m.id!),
          ),
        ),
      ),
    );
    await _executar(_recarregarListas);
    if (m == null) return;

    if (_f.magias.any((x) => x.id == m.id)) {
      _aviso('Esta ficha já conhece "${m.nome}".');
      return;
    }

    await _executar(() async {
      await FichaService.instance.adicionarMagia(_f.id!, m.id!);
      await _recarregarListas();
    });
  }

  Future<void> _removerMagia(Magia m) => _executar(() async {
    await FichaService.instance.removerMagia(_f.id!, m.id!);
    await _recarregarListas();
  });

  Future<void> _adicionarHabilidade() async {
    final hab = await Navigator.push<Habilidade>(
      context,
      MaterialPageRoute(
        builder: (_) => SelecaoScreen<Habilidade>(
          titulo: 'Escolher habilidade',
          carregar: () async {
            final todas = await HabilidadeService.instance.listar();
            final ja = _f.habilidades.map((h) => h.id).toSet();
            final compativeis = _f.tipo == TipoFicha.personagem
                ? ['ambos', 'personagem']
                : ['ambos', 'criatura'];
            return todas
                .where(
                  (h) =>
                      compativeis.contains(h.para) &&
                      !ja.contains(h.id) &&
                      (h.mesaId == null || h.mesaId == _f.mesaId),
                )
                .toList();
          },
          tituloDe: (h) => h.nome,
          subtituloDe: (h) => [
            h.mesaNome ?? 'Global',
            if (h.custo.isNotEmpty) 'Custo ${h.custo}',
            if (h.cooldown.isNotEmpty) 'CD ${h.cooldown}',
          ].join(' · '),
          leadingDe: (h) => const Icon(Icons.bolt),
          vazio:
              'Nenhuma habilidade disponível.\nPeça ao mestre para cadastrar.',
        ),
      ),
    );
    if (hab == null) return;

    await _executar(() async {
      await FichaService.instance.adicionarHabilidade(_f.id!, hab.id!);
      await _recarregarListas();
    });
  }

  Future<void> _removerHabilidade(Habilidade h) => _executar(() async {
    await FichaService.instance.removerHabilidade(_f.id!, h.id!);
    await _recarregarListas();
  });

  Future<void> _finalizarCena() => _executar(() async {
    await FichaService.instance.finalizarCena(_f.id!);
    await _recarregarListas();
    if (mounted) _aviso('Cena finalizada: efeitos de cena removidos.');
  });

  // ---------- Peças da tela ----------

  Widget _titulo(String texto, {Widget? acao}) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (acao != null) acao,
      ],
    ),
  );

  Widget _botaoAdicionar(VoidCallback f) => TextButton.icon(
    onPressed: f,
    icon: const Icon(Icons.add),
    label: const Text('Adicionar'),
  );

  Widget _campoNumero(
    String rotulo,
    TextEditingController c, {
    VoidCallback? aoConcluir,
  }) => SizedBox(
    width: 110,
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'-?\d*'))],
      onEditingComplete: aoConcluir == null
          ? null
          : () {
              aoConcluir();
              FocusScope.of(context).unfocus();
            },
      onTapOutside: aoConcluir == null ? null : (_) => aoConcluir(),
      decoration: InputDecoration(
        labelText: rotulo,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  Future<void> _gravarImagem(String url) async {
    final antiga = _f.imagemUrl; // 1) guarda a antiga ANTES de trocar

    setState(() => _f.imagemUrl = url);

    // 2) Ficha já salva: grava na hora. Ficha nova: vai no primeiro Salvar.
    if (_f.id != null) {
      try {
        await FichaService.instance.definirImagem(_f.id!, url);
      } catch (e) {
        // Falhou: volta para a antiga e não apaga nada
        if (mounted) {
          setState(() => _f.imagemUrl = antiga);
          _aviso(_mensagemDe(e));
        }
        return;
      }
    }

    // 3) Só agora, com a nova gravada, apaga a antiga (se for do nosso bucket)
    const marca = '/object/public/fichas/';
    if (antiga.isNotEmpty && antiga != url && antiga.contains(marca)) {
      final caminho = antiga.split(marca).last;
      try {
        await Supabase.instance.client.storage.from('fichas').remove([caminho]);
      } catch (_) {}
    }
  }

  Future<void> _alterarImagem() async {
    final c = TextEditingController(text: _f.imagemUrl);
    final escolha = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alterar imagem'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, '__upload__'),
                icon: const Icon(Icons.upload_file),
                label: const Text('Enviar arquivo'),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Funciona com imagens do Pinterest, ChatGPT, Drive... '
              'salve no aparelho e escolha o arquivo.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: c,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Ou cole um link direto (Imgur etc.)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          if (_f.imagemUrl.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: const Text('Remover'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (escolha == null || !mounted) return;

    if (escolha == '__upload__') {
      try {
        final url = await ImagemService.instance.escolherEEnviar();
        if (url != null && mounted) await _gravarImagem(url);
      } catch (e) {
        if (mounted) _aviso(_mensagemDe(e));
      }
      return;
    }
    await _gravarImagem(escolha);
  }

  Widget _blocoImagem() {
    final url = _f.imagemUrl;
    return Center(
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: url.isEmpty
                ? Container(
                    height: 140,
                    width: 140,
                    color: Colors.black26,
                    child: Icon(
                      _f.tipo == TipoFicha.criatura ? Icons.pets : Icons.person,
                      size: 64,
                    ),
                  )
                : Image.network(
                    url,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Não foi possível carregar a imagem.'),
                    ),
                  ),
          ),
          TextButton.icon(
            onPressed: _alterarImagem,
            icon: const Icon(Icons.image),
            label: const Text('Alterar imagem'),
          ),
        ],
      ),
    );
  }

  Widget _campoMesa() {
    if (_f.tipo == TipoFicha.criatura) {
      String nome = _f.mesaNome ?? '...';
      final encontradas = _mesas.where((m) => m.id == _f.mesaId);
      if (encontradas.isNotEmpty) {
        nome = encontradas.first.nome;
      }
      return Text('Mesa: $nome');
    }

    final itens = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(value: null, child: Text('Sem mesa')),
      for (final m in _mesas)
        DropdownMenuItem<String?>(value: m.id, child: Text(m.nome)),
      if (_f.mesaId != null && !_mesas.any((m) => m.id == _f.mesaId))
        DropdownMenuItem<String?>(
          value: _f.mesaId,
          child: Text(_f.mesaNome ?? 'Mesa atual'),
        ),
    ];

    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Mesa',
        border: OutlineInputBorder(),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          isExpanded: true,
          isDense: true,
          value: _f.mesaId,
          items: itens,
          onChanged: (v) => setState(() => _f.mesaId = v),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ehCriatura = _f.tipo == TipoFicha.criatura;
    final salva = _f.id != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          salva ? _f.nome : (ehCriatura ? 'Nova criatura' : 'Novo personagem'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.casino),
            tooltip: 'Dados e ações',
            onPressed: _abrirDados,
          ),
          if (salva)
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Excluir',
              onPressed: _excluir,
            ),
          IconButton(
            icon: _salvando
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            tooltip: 'Salvar',
            onPressed: _salvando ? null : _salvar,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _blocoImagem(),
                  const SizedBox(height: 8),
                  if (ehCriatura) ...[
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('Racional')),
                        ButtonSegment(value: false, label: Text('Irracional')),
                      ],
                      selected: {_f.racional},
                      onSelectionChanged: (s) => _mudarRacional(s.first),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _nome,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _classe,
                    decoration: const InputDecoration(
                      labelText: 'Classe',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // === CAMPO DE IDADE ADICIONADO ===
                  if (_f.temInventario) ...[
                    TextFormField(
                      controller: _idade,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Idade',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  _campoMesa(),
                  const SizedBox(height: 12),

                  _titulo('Combate'),
                  Wrap(spacing: 12, runSpacing: 12, children: [
                    _campoNumero('PV', _pv),
                    _campoNumero('PV máx', _pvMax),
                    _campoNumero('ARC', _arc),
                    _campoNumero('ARC máx', _arcMax),
                    _campoNumero('PA/turno', _pa),
                    _campoNumero('CA', _ca,
                        aoConcluir: () => setState(_mostrarTotais)),
                    _campoNumero('EQ', _eq,
                        aoConcluir: () => setState(_mostrarTotais)),
                    _campoNumero('MT', _mt,
                        aoConcluir: () => setState(_mostrarTotais)),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                    'CA, EQ e MT já incluem as armaduras equipadas '
                    '(+${_f.bonusCa} / +${_f.bonusEq} / +${_f.bonusMt}). '
                    'Valores menores voltam a esse mínimo.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  
                  _titulo('Atributos'),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final e in _f.atributos.entries)
                        _campoNumero(e.key, _ctrl('a:${e.key}', e.value)),
                    ],
                  ),

                  _titulo('Modificadores'),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final n in _f.nomesModificadores)
                        _campoNumero(
                          n,
                          _ctrl('m:$n', _f.modificadores[n] ?? 0),
                        ),
                    ],
                  ),

                  // Efeitos ativos
                  if (salva) ...[
                    _titulo(
                      'Efeitos ativos',
                      acao: TextButton.icon(
                        onPressed: _finalizarCena,
                        icon: const Icon(Icons.flag),
                        label: const Text('Finalizar cena'),
                      ),
                    ),
                    if (_f.efeitos.isEmpty)
                      const Text('Nenhum.')
                    else
                      for (final e in _f.efeitos)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.auto_awesome),
                          title: Text(e.nome),
                          subtitle: Text(
                            [
                              e.duracao,
                              if (e.descricao.isNotEmpty) e.descricao,
                            ].join(' · '),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: 'Remover efeito',
                            onPressed: () => _executar(() async {
                              await FichaService.instance.removerEfeito(e.id);
                              await _recarregarListas();
                            }),
                          ),
                        ),
                  ],

                  if (_f.temInventario) ...[
                    _titulo(
                      'Inventário',
                      acao: salva ? _botaoAdicionar(_adicionarItem) : null,
                    ),
                    if (!salva)
                      const Text('Salve a ficha para adicionar itens.')
                    else if (_f.itens.isEmpty)
                      const Text('Vazio.')
                    else
                      for (final i in _f.itens)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: i.item.categoria == 'Armadura'
                              ? Tooltip(
                                  message: 'Equipado',
                                  child: Checkbox(
                                    value: i.equipado,
                                    onChanged: (v) => _equipar(i, v ?? false),
                                  ),
                                )
                              : null,
                          title: Text(i.item.nome),
                          subtitle: Text(i.item.resumo),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () =>
                                    _mudarQuantidade(i, i.quantidade - 1),
                              ),
                              Text('${i.quantidade}'),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () =>
                                    _mudarQuantidade(i, i.quantidade + 1),
                              ),
                            ],
                          ),
                        ),
                  ],

                  _titulo(
                    'Magias',
                    acao: salva ? _botaoAdicionar(_adicionarMagia) : null,
                  ),
                  if (!salva)
                    const Text('Salve a ficha para adicionar magias.')
                  else if (_f.magias.isEmpty)
                    const Text('Nenhuma.')
                  else
                    for (final m in _f.magias)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(m.nome),
                        subtitle: Text(m.resumo),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _removerMagia(m),
                        ),
                      ),

                  _titulo(
                    'Habilidades',
                    acao: salva ? _botaoAdicionar(_adicionarHabilidade) : null,
                  ),
                  if (!salva)
                    const Text('Salve a ficha para adicionar habilidades.')
                  else if (_f.habilidades.isEmpty)
                    const Text('Nenhuma.')
                  else
                    for (final h in _f.habilidades)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(h.nome),
                        subtitle: Text(
                          [
                            if (h.custo.isNotEmpty) 'Custo ${h.custo}',
                            if (h.cooldown.isNotEmpty) 'CD ${h.cooldown}',
                            if (h.descricao.isNotEmpty) h.descricao,
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _removerHabilidade(h),
                        ),
                      ),

                  if (ehCriatura) ...[
                    _titulo('Habilidade passiva'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.lock),
                              title: Text('Punição'),
                              subtitle: Text(
                                'Ativa sozinha quando um contra-ataque contra '
                                'esta criatura falha. Não pode ser usada manualmente.',
                              ),
                            ),
                            TextField(
                              controller: _punicao,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Efeito da Punição',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  _titulo('Anotações'),
                  TextFormField(
                    controller: _anotacoes,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
