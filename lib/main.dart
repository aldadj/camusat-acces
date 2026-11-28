import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const App());

// ───────────────────────── Palette (marine + rouge du logo) ─────────────────
const kNavy = Color(0xFF0B1F3A);
const kNavy2 = Color(0xFF16345F);
const kAccent = Color(0xFFE11D2E); // rouge du logo, utilisé avec parcimonie
const kBg = Color(0xFFF3F5F9);
const kInk = Color(0xFF0F172A);
const kMuted = Color(0xFF64748B);
const kBorder = Color(0xFFE2E8F0);
const kTint = Color(0xFFEAF0F8); // bleu très clair
const kWhatsApp = Color(0xFF1FA855);

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: kNavy,
      primary: kNavy,
      secondary: kAccent,
      surface: Colors.white,
    );
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return MaterialApp(
      title: "Demande d'accès",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: kBg,
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: kInk,
              displayColor: kInk,
            ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          labelStyle: const TextStyle(color: kMuted),
          border: border(kBorder),
          enabledBorder: border(kBorder),
          focusedBorder: border(kNavy2, 1.6),
        ),
        checkboxTheme: CheckboxThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: kNavy,
          contentTextStyle: const TextStyle(color: Colors.white),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: const AccessForm(),
    );
  }
}

const tickets = <String, IconData>{
  'Refueling': Icons.local_gas_station_rounded,
  'Maintenance préventive': Icons.build_circle_outlined,
  'Maintenance curative': Icons.handyman_outlined,
  'Commissioning (nouveau site)': Icons.add_location_alt_outlined,
  'Commissioning (ancien site)': Icons.settings_input_antenna_rounded,
};

/// Site + FME(s) responsables, lus dans assets/sites.txt (format : SITE|FME1;FME2).
class SiteEntry {
  SiteEntry(this.name, this.fmes);
  final String name;
  final List<String> fmes;
}

String _siteKey(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

Future<List<SiteEntry>> _loadSites(String path) async {
  final raw = await rootBundle.loadString(path);
  final seen = <String>{};
  final out = <SiteEntry>[];
  for (final line in raw.split('\n')) {
    final l = line.trim();
    if (l.isEmpty) continue;
    final i = l.indexOf('|');
    final name = (i < 0 ? l : l.substring(0, i)).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (name.isEmpty || !seen.add(_siteKey(name))) continue;
    final fmes = i < 0
        ? <String>[]
        : l
            .substring(i + 1)
            .split(';')
            .map((e) => e.replaceAll(RegExp(r'\s+'), ' ').trim())
            .where((e) => e.isNotEmpty)
            .toList();
    out.add(SiteEntry(name, fmes));
  }
  return out;
}

Future<List<String>> _loadList(String path) async {
  final raw = await rootBundle.loadString(path);
  final seen = <String>{};
  final out = <String>[];
  for (final line in raw.split('\n')) {
    final v = line.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (v.isNotEmpty && seen.add(v)) out.add(v);
  }
  return out;
}

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c');

// ───────────────────────── Composants ──────────────────────────────────────

/// Apparition douce (fondu + glissement), échelonnée.
class FadeSlide extends StatelessWidget {
  const FadeSlide({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + index * 80),
      curve: Curves.easeOutCubic,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: c),
      ),
      child: child,
    );
  }
}

/// Carte de section numérotée.
class Section extends StatelessWidget {
  const Section({
    super.key,
    required this.step,
    required this.title,
    required this.child,
    this.done = false,
    this.trailing,
  });
  final int step;
  final String title;
  final Widget child;
  final bool done;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B1F3A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done ? kWhatsApp : kNavy,
                  shape: BoxShape.circle,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: done
                      ? const Icon(Icons.check_rounded,
                          key: ValueKey('ok'), size: 16, color: Colors.white)
                      : Text('$step',
                          key: const ValueKey('n'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    letterSpacing: .1,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// Effet d'appui (légère réduction).
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});
  final Widget child;
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 110),
        child: widget.child,
      ),
    );
  }
}

// ───────────────────────── Écran principal ─────────────────────────────────

class AccessForm extends StatefulWidget {
  const AccessForm({super.key});

  @override
  State<AccessForm> createState() => _AccessFormState();
}

class _AccessFormState extends State<AccessForm> {
  static const _rowH = 46.0;
  static const _visibleRows = 2;

  List<SiteEntry> _sites = [];
  final Map<String, SiteEntry> _siteByKey = {};
  List<String> _fmes = [];
  bool _loading = true;

  // Site dont les FME ont été cochés automatiquement
  String? _appliedSite;
  List<String> _siteFmes = [];

  final _siteCtrl = TextEditingController();
  final _siteFocus = FocusNode();
  final _fmeSearch = TextEditingController();
  final _motif = TextEditingController();
  final _eta = TextEditingController();
  final _vehicule = TextEditingController();
  final _fmeScroll = ScrollController();

  final Set<String> _selectedFmes = {};
  final Set<String> _selectedTickets = {};
  String _fmeFilter = '';
  bool _showPreview = false;

  @override
  void initState() {
    super.initState();
    Future.wait([_loadSites('assets/sites.txt'), _loadList('assets/fme.txt')])
        .then((r) {
      if (!mounted) return;
      setState(() {
        _sites = r[0] as List<SiteEntry>;
        for (final s in _sites) {
          _siteByKey[_siteKey(s.name)] = s;
        }
        _fmes = r[1] as List<String>;
        _loading = false;
      });
    });
  }

  /// Coche automatiquement les FME du site choisi (modifiable ensuite à la main).
  void _applySite(String text) {
    final entry = _siteByKey[_siteKey(text)];
    if (entry == null) {
      // le texte ne correspond plus à un site connu : on retire l'aide, on garde les coches
      if (_appliedSite != null) {
        setState(() {
          _appliedSite = null;
          _siteFmes = [];
        });
      }
      return;
    }
    if (_appliedSite == entry.name) return;
    final known = entry.fmes.where(_fmes.contains).toList();
    setState(() {
      _appliedSite = entry.name;
      _siteFmes = known;
      _selectedFmes
        ..clear()
        ..addAll(known);
      _fmeSearch.clear();
      _fmeFilter = '';
    });
    if (_fmeScroll.hasClients) _fmeScroll.jumpTo(0);
  }

  @override
  void dispose() {
    _siteCtrl.dispose();
    _siteFocus.dispose();
    _fmeSearch.dispose();
    _motif.dispose();
    _eta.dispose();
    _vehicule.dispose();
    _fmeScroll.dispose();
    super.dispose();
  }

  // état de complétion
  bool get _siteOk => _siteCtrl.text.trim().isNotEmpty;
  bool get _fmeOk => _selectedFmes.isNotEmpty;
  bool get _motifOk => _motif.text.trim().isNotEmpty;
  bool get _ticketOk => _selectedTickets.isNotEmpty;
  bool get _etaOk => _eta.text.trim().isNotEmpty;
  // Champs obligatoires : site, FME, motif, ticket, ETA (le véhicule est facultatif)
  static const _requiredCount = 5;
  int get _doneCount =>
      [_siteOk, _fmeOk, _motifOk, _ticketOk, _etaOk].where((e) => e).length;

  String get _today {
    final d = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  String _compose() {
    final techs = _fmes.where(_selectedFmes.contains).join(', ');
    final veh = _vehicule.text.trim();
    return "Demande d'accès\n"
        'Société : camusat\n'
        'Site : ${_siteCtrl.text.trim()}\n'
        'Techniciens : $techs\n'
        'Motif : ${_motif.text.trim()}\n'
        'Ticket : ${tickets.keys.where(_selectedTickets.contains).join(', ')}\n'
        'ETA : ${_eta.text.trim()} min\n'
        '${veh.isEmpty ? '' : 'Véhicule : $veh\n'}'
        'Date : $_today';
  }

  String? _validated() {
    final missing = <String>[];
    if (!_siteOk) missing.add('le site');
    if (!_fmeOk) missing.add('au moins un technicien');
    if (!_motifOk) missing.add('le motif');
    if (!_ticketOk) missing.add('le ticket');
    if (!_etaOk) missing.add("l'ETA");
    if (missing.isNotEmpty) {
      _snack('À renseigner : ${missing.join(', ')}', error: true);
      return null;
    }
    return _compose();
  }

  void _snack(String m, {bool error = false}) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Row(children: [
          Icon(error ? Icons.info_outline_rounded : Icons.check_circle_rounded,
              color: error ? const Color(0xFFFFB4AB) : const Color(0xFF7CE3A1)),
          const SizedBox(width: 10),
          Expanded(child: Text(m)),
        ]),
      ));
  }

  Future<void> _copy() async {
    final m = _validated();
    if (m == null) return;
    await Clipboard.setData(ClipboardData(text: m));
    _snack('Message copié');
  }

  Future<void> _whatsapp() async {
    final m = _validated();
    if (m == null) return;
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(m)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) _snack("Impossible d'ouvrir WhatsApp", error: true);
  }

  Future<void> _share() async {
    final m = _validated();
    if (m == null) return;
    await Share.share(m);
  }

  void _reset() {
    setState(() {
      _siteCtrl.clear();
      _motif.clear();
      _eta.clear();
      _vehicule.clear();
      _selectedFmes.clear();
      _selectedTickets.clear();
      _appliedSite = null;
      _siteFmes = [];
      _fmeSearch.clear();
      _fmeFilter = '';
      _showPreview = false;
    });
    _snack('Formulaire réinitialisé');
  }

  // ───────────── build ─────────────

  @override
  Widget build(BuildContext context) {
    if (_loading) return _splash();

    final sections = <Widget>[
      _siteSection(),
      _fmeSection(),
      _detailsSection(),
      _ticketSection(),
      _previewSection(),
    ];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _hero()),
          SliverToBoxAdapter(
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    children: [
                      for (var i = 0; i < sections.length; i++) ...[
                        FadeSlide(index: i, child: sections[i]),
                        const SizedBox(height: 14),
                      ],
                      const Text(
                        'Camusat · Demande d\'accès',
                        style: TextStyle(color: kMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _actionBar(),
    );
  }

  Widget _splash() => Scaffold(
        backgroundColor: kNavy,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo.png', width: 120),
              const SizedBox(height: 28),
              const SizedBox(
                width: 150,
                child: LinearProgressIndicator(
                  color: kAccent,
                  backgroundColor: Colors.white24,
                  minHeight: 3,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
              ),
            ],
          ),
        ),
      );

  // En-tête marine avec logo, titre et progression
  Widget _hero() {
    final progress = _doneCount / _requiredCount;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kNavy, kNavy2],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 22),
              child: Column(
                children: [
                  Row(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.7, end: 1),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.elasticOut,
                        builder: (_, t, c) =>
                            Transform.scale(scale: t, child: c),
                        child: Image.asset('assets/images/logo.png',
                            width: 84, height: 84),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Demande d'accès",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .2,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Camusat · Intervention sur site',
                              style: TextStyle(
                                  color: Color(0xFFB8C7DD), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Réinitialiser',
                        onPressed: _reset,
                        icon: const Icon(Icons.restart_alt_rounded,
                            color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOut,
                          builder: (_, v, __) => LinearProgressIndicator(
                            value: v,
                            minHeight: 6,
                            color: v >= 1 ? const Color(0xFF7CE3A1) : kAccent,
                            backgroundColor: Colors.white24,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          '$_doneCount/$_requiredCount',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 1 · Site
  Widget _siteSection() {
    return Section(
      step: 1,
      title: 'Site',
      done: _siteOk,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _infoTile(Icons.apartment_rounded, 'Société', 'camusat')),
              const SizedBox(width: 10),
              Expanded(child: _infoTile(Icons.event_rounded, 'Date', _today)),
            ],
          ),
          const SizedBox(height: 12),
          _siteField(),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: kTint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: kNavy2),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(fontSize: 11, color: kMuted)),
                  Text(value,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _siteField() {
    return LayoutBuilder(builder: (context, box) {
      return RawAutocomplete<String>(
        textEditingController: _siteCtrl,
        focusNode: _siteFocus,
        optionsBuilder: (v) {
          final q = _norm(v.text.trim());
          if (q.isEmpty) return const Iterable<String>.empty();
          final starts = <String>[];
          final contains = <String>[];
          for (final e in _sites) {
            final s = e.name;
            final n = _norm(s);
            if (n.startsWith(q)) {
              starts.add(s);
            } else if (n.contains(q)) {
              contains.add(s);
            }
          }
          return [...starts, ...contains].take(40);
        },
        fieldViewBuilder: (context, ctrl, focus, onSubmit) => TextField(
          controller: ctrl,
          focusNode: focus,
          decoration: InputDecoration(
            labelText: 'Nom du site',
            hintText: 'Tapez pour rechercher…',
            prefixIcon: const Icon(Icons.search_rounded, color: kNavy2),
            suffixIcon: ctrl.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () {
                      ctrl.clear();
                      setState(() {});
                      _applySite('');
                    },
                  ),
          ),
          onChanged: (v) {
            setState(() {});
            _applySite(v);
          },
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 8,
            shadowColor: Colors.black26,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(maxHeight: 260, maxWidth: box.maxWidth),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: kBorder),
                itemBuilder: (_, i) {
                  final o = options.elementAt(i);
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined,
                        size: 18, color: kNavy2),
                    title: Text(o),
                    hoverColor: kTint,
                    onTap: () {
                      onSelected(o);
                      setState(() {});
                    },
                  );
                },
              ),
            ),
          ),
        ),
        onSelected: (v) {
          setState(() {});
          _applySite(v);
        },
      );
    });
  }

  // 2 · Techniciens
  Widget _fmeSection() {
    // Les FME du site choisi sont placés en tête de liste
    final ordered = [
      ..._siteFmes,
      ..._fmes.where((n) => !_siteFmes.contains(n)),
    ];
    final filtered = _fmeFilter.isEmpty
        ? ordered
        : ordered.where((n) => _norm(n).contains(_norm(_fmeFilter))).toList();
    final selected = _fmes.where(_selectedFmes.contains).toList();
    final siteEntry =
        _appliedSite == null ? null : _siteByKey[_siteKey(_appliedSite!)];

    return Section(
      step: 2,
      title: 'Techniciens (FME)',
      done: _fmeOk,
      trailing: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: Container(
          key: ValueKey(selected.length),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: selected.isEmpty ? kTint : kNavy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${selected.length} sélectionné${selected.length > 1 ? 's' : ''}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected.isEmpty ? kMuted : Colors.white,
            ),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (siteEntry != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: kTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      size: 16, color: kNavy2),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _siteFmes.isEmpty
                          ? 'Aucun FME associé à ${siteEntry.name} : choisissez-les ci-dessous.'
                          : 'FME de ${siteEntry.name} cochés automatiquement. Vous pouvez décocher ou en ajouter d\'autres.',
                      style: const TextStyle(fontSize: 12.5, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: selected.isEmpty
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: selected
                                .map((n) => InputChip(
                                      label: Text(n,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600)),
                                      backgroundColor: kTint,
                                      side: BorderSide.none,
                                      deleteIconColor: kNavy2,
                                      visualDensity: VisualDensity.compact,
                                      onDeleted: () => setState(
                                          () => _selectedFmes.remove(n)),
                                    ))
                                .toList(),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(_selectedFmes.clear),
                          style: TextButton.styleFrom(
                              foregroundColor: kAccent,
                              visualDensity: VisualDensity.compact),
                          child: const Text('Effacer'),
                        ),
                      ],
                    ),
                  ),
          ),
          TextField(
            controller: _fmeSearch,
            decoration: InputDecoration(
              hintText: 'Rechercher un technicien…',
              prefixIcon: const Icon(Icons.search_rounded, color: kNavy2),
              suffixIcon: _fmeFilter.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => setState(() {
                        _fmeSearch.clear();
                        _fmeFilter = '';
                      }),
                    ),
            ),
            onChanged: (v) => setState(() => _fmeFilter = v.trim()),
          ),
          const SizedBox(height: 10),
          // 4 lignes visibles maximum, le reste défile
          Container(
            height: _rowH * _visibleRows,
            decoration: BoxDecoration(
              color: const Color(0xFFFAFBFD),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: filtered.isEmpty
                ? const Center(
                    child: Text('Aucun technicien trouvé',
                        style: TextStyle(color: kMuted)))
                : Scrollbar(
                    controller: _fmeScroll,
                    thumbVisibility: true,
                    child: ListView.builder(
                      controller: _fmeScroll,
                      itemExtent: _rowH,
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final n = filtered[i];
                        final on = _selectedFmes.contains(n);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          decoration: BoxDecoration(
                            color: on ? kTint : Colors.transparent,
                            border: i == 0
                                ? null
                                : const Border(
                                    top: BorderSide(color: kBorder, width: .6)),
                          ),
                          child: CheckboxListTile(
                            dense: true,
                            activeColor: kNavy,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              n,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight:
                                    on ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                            value: on,
                            onChanged: (v) => setState(() {
                              v == true
                                  ? _selectedFmes.add(n)
                                  : _selectedFmes.remove(n);
                            }),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${filtered.length} résultat${filtered.length > 1 ? 's' : ''} · faites défiler pour voir plus',
              style: const TextStyle(fontSize: 11.5, color: kMuted),
            ),
          ),
        ],
      ),
    );
  }

  // 3 · Détails
  Widget _detailsSection() {
    return Section(
      step: 3,
      title: "Détails de l'intervention",
      done: _motifOk && _etaOk,
      child: Column(
        children: [
          TextField(
            controller: _motif,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Motif',
              prefixIcon: Icon(Icons.notes_rounded, color: kNavy2),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _eta,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'ETA',
                    suffixText: 'min',
                    prefixIcon: Icon(Icons.timer_outlined, color: kNavy2),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _vehicule,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Véhicule',
                    hintText: 'facultatif',
                    prefixIcon:
                        Icon(Icons.directions_car_outlined, color: kNavy2),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 4 · Ticket
  Widget _ticketSection() {
    return Section(
      step: 4,
      title: 'Type de ticket (plusieurs choix possibles)',
      done: _ticketOk,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: tickets.entries.map((e) {
          final on = _selectedTickets.contains(e.key);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: on ? kNavy : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? kNavy : kBorder, width: 1.2),
              boxShadow: on
                  ? const [
                      BoxShadow(
                        color: Color(0x330B1F3A),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      )
                    ]
                  : const [],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  on
                      ? _selectedTickets.remove(e.key)
                      : _selectedTickets.add(e.key);
                });
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(e.value,
                        size: 18, color: on ? Colors.white : kNavy2),
                    const SizedBox(width: 8),
                    Text(
                      e.key,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: on ? Colors.white : kInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // 5 · Aperçu
  Widget _previewSection() {
    return Section(
      step: 5,
      title: 'Aperçu du message',
      trailing: Switch(
        value: _showPreview,
        activeColor: kNavy,
        onChanged: (v) => setState(() => _showPreview = v),
      ),
      child: AnimatedCrossFade(
        duration: const Duration(milliseconds: 280),
        crossFadeState: _showPreview
            ? CrossFadeState.showSecond
            : CrossFadeState.showFirst,
        firstChild: const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Activez pour voir le message tel qu\'il sera envoyé.',
            style: TextStyle(color: kMuted, fontSize: 13),
          ),
        ),
        secondChild: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFDCF8C6), // bulle WhatsApp
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14),
              topRight: Radius.circular(14),
              bottomLeft: Radius.circular(14),
              bottomRight: Radius.circular(3),
            ),
          ),
          child: SelectableText(
            _compose(),
            style: const TextStyle(height: 1.5, fontSize: 14),
          ),
        ),
      ),
    );
  }

  // Barre d'actions fixe en bas
  Widget _actionBar() {
    final ready = _doneCount == _requiredCount;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder)),
        boxShadow: [
          BoxShadow(
              color: Color(0x100B1F3A), blurRadius: 8, offset: Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1, // sans ça, le Center prend tout l'écran
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              child: Row(
                children: [
                  _iconAction(Icons.copy_rounded, 'Copier', _copy),
                  const SizedBox(width: 6),
                  _iconAction(Icons.ios_share_rounded, 'Partager', _share),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PressScale(
                      child: SizedBox(
                        height: 38,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                ready ? kWhatsApp : const Color(0xFF8FA3B8),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _whatsapp,
                          icon: const Icon(Icons.send_rounded, size: 16),
                          label: const Text(
                            'Envoyer sur WhatsApp',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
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

  Widget _iconAction(IconData icon, String tip, VoidCallback onTap) {
    return PressScale(
      child: Tooltip(
        message: tip,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(38, 38),
            fixedSize: const Size(38, 38),
            padding: EdgeInsets.zero,
            foregroundColor: kNavy,
            side: const BorderSide(color: kBorder, width: 1.2),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }
}
