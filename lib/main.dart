import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const MethodChannel kHome = MethodChannel('com.qin.phonehome/launcher');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
  runApp(const PhoneHomeApp());
}

class PhoneHomeApp extends StatelessWidget {
  const PhoneHomeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Phone Home',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF04070D),
        focusColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        splashColor: const Color(0x1838BDF8),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF38BDF8),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: FocusTraversalGroup(
        policy: ReadingOrderTraversalPolicy(),
        child: const LauncherPage(),
      ),
    );
  }
}

class _KeyTile extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double radius;
  final EdgeInsetsGeometry? margin;

  const _KeyTile({
    required this.child,
    required this.onTap,
    this.radius = 20,
    this.margin,
  });

  @override
  State<_KeyTile> createState() => _KeyTileState();
}

class _KeyTileState extends State<_KeyTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) {
        if (_focused != f) setState(() => _focused = f);
      },
      onKeyEvent: (_, ev) {
        if (ev is KeyDownEvent &&
            (ev.logicalKey == LogicalKeyboardKey.enter ||
                ev.logicalKey == LogicalKeyboardKey.numpadEnter ||
                ev.logicalKey == LogicalKeyboardKey.select ||
                ev.logicalKey == LogicalKeyboardKey.space)) {
          widget.onTap();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedScale(
        scale: _focused ? 1.04 : 1.0,
        duration: const Duration(milliseconds: 130),
        child: Container(
          margin: widget.margin,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: _focused ? const Color(0xFF38BDF8) : Colors.transparent,
              width: _focused ? 2.0 : 0,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(widget.radius),
            child: InkWell(
              focusColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              borderRadius: BorderRadius.circular(widget.radius),
              onTap: widget.onTap,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class OneUiRing extends StatelessWidget {
  final int percent;
  final bool active;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const OneUiRing({
    super.key,
    required this.percent,
    required this.active,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final target = !active
        ? 0.0
        : (percent >= 0 ? percent.clamp(0, 100) / 100.0 : 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: target),
            duration: const Duration(milliseconds: 420),
            builder: (_, v, __) => CustomPaint(
              painter: _OneUiArcPainter(
                progress: v,
                color: active ? color : const Color(0xFF334155),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 17,
                  color: active ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10.2, fontWeight: FontWeight.w800),
        ),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 9.2, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}

class _OneUiArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  _OneUiArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.4
        ..color = const Color(0x26FFFFFF),
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.4
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OneUiArcPainter old) =>
      old.progress != progress || old.color != color;
}
class LauncherPage extends StatefulWidget {
  const LauncherPage({super.key});

  @override
  State<LauncherPage> createState() => _LauncherPageState();
}

class _LauncherPageState extends State<LauncherPage> {
  static const _weekdays = [
    '',
    'שני',
    'שלישי',
    'רביעי',
    'חמישי',
    'שישי',
    'שבת',
    'ראשון',
  ];

  final _pageCtrl = PageController();
  final _drawerCtrl = PageController();
  final _searchCtrl = TextEditingController();
  final _vaultPinCtrl = TextEditingController();
  final _adminPinCtrl = TextEditingController();
  final _folderNameCtrl = TextEditingController();
  final _keyFocus = FocusNode();

  SharedPreferences? _prefs;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  bool _loaded = false;
  bool _setupDone = false;

  String _vaultPin = '';
  String _adminPin = '';
  String _vaultTrigger = 'three_right';
  String _adminTrigger = 'three_left';

  int _cols = 3;
  int _rows = 3;
  bool _useDrawer = false;
  bool _showSearch = true;
  String _pageFx = 'slide';

  double _iconSize = 40.0;
  String _iconShape = 'squircle';
  bool _showLabels = true;
  double _labelSize = 11.0;

  bool _clock24 = true;
  bool _showSeconds = false;
  bool _showHebrewDate = true;
  bool _showPhoneRing = true;
  bool _showBtRing = true;
  bool _showAcRing = true;

  String _view = 'home';
  int _curPage = 0;
  int _curDrawerPage = 0;
  String _query = '';
  String _keyBuf = '';
  String? _openFolderId;

  int _phoneBat = -1;
  bool _charging = false;
  bool _btConnected = false;
  int _btBat = -1;
  String _btName = '';
  bool _acKnown = false;
  bool _acPower = false;
  String _acRoom = 'מזגן';
  int _acTemp = 23;
  String _acMode = 'cool';

  List<Map<String, dynamic>> _apps = [];
  Map<String, Uint8List> _icons = {};
  List<String> _homeOrder = [];
  Map<String, String> _zones = {};
  List<Map<String, dynamic>> _folders = [];
  Map<String, String> _digitShortcuts = {};

  final Map<int, Offset> _pointers = {};
  double _startX = 0;
  double _singleStartY = 0;
  bool _threeSwipe = false;

  @override
  void initState() {
    super.initState();
    kHome.setMethodCallHandler((call) async {
      if (call.method == 'onStatusChanged') {
        await _refreshStatus();
      } else if (call.method == 'onShake') {
        if (_vaultTrigger == 'shake') await _promptSecret('vault');
        if (_adminTrigger == 'shake') await _promptSecret('admin');
      }
    });
    _startClock();
    _boot();
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(
      Duration(seconds: _showSeconds ? 1 : 15),
      (_) {
        if (mounted) setState(() => _now = DateTime.now());
        if (_now.second % 15 == 0) unawaited(_refreshStatus());
      },
    );
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _pageCtrl.dispose();
    _drawerCtrl.dispose();
    _searchCtrl.dispose();
    _vaultPinCtrl.dispose();
    _adminPinCtrl.dispose();
    _folderNameCtrl.dispose();
    _keyFocus.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    _setupDone = p.getBool('ph4_setup_done') ?? false;
    _vaultPin = p.getString('ph4_vault_pin') ?? '';
    _adminPin = p.getString('ph4_admin_pin') ?? '';
    _vaultPinCtrl.text = _vaultPin;
    _adminPinCtrl.text = _adminPin;
    _vaultTrigger = p.getString('ph4_vault_trig') ?? 'three_right';
    _adminTrigger = p.getString('ph4_admin_trig') ?? 'three_left';
    _cols = (p.getInt('ph4_cols') ?? 3).clamp(2, 4);
    _rows = (p.getInt('ph4_rows') ?? 3).clamp(2, 4);
    _useDrawer = p.getBool('ph4_use_drawer') ?? false;
    _showSearch = p.getBool('ph4_show_search') ?? true;
    _pageFx = p.getString('ph4_page_fx') ?? 'slide';
    _iconSize = (p.getDouble('ph4_icon_size') ?? 40.0).clamp(28.0, 54.0);
    _iconShape = p.getString('ph4_icon_shape') ?? 'squircle';
    _showLabels = p.getBool('ph4_show_labels') ?? true;
    _labelSize = (p.getDouble('ph4_label_size') ?? 11.0).clamp(9.0, 14.0);
    _clock24 = p.getBool('ph4_clock_24') ?? true;
    _showSeconds = p.getBool('ph4_show_sec') ?? false;
    _showHebrewDate = p.getBool('ph4_heb_date') ?? true;
    _showPhoneRing = p.getBool('ph4_ring_phone') ?? true;
    _showBtRing = p.getBool('ph4_ring_bt') ?? true;
    _showAcRing = p.getBool('ph4_ring_ac') ?? true;
    _homeOrder = p.getStringList('ph4_home_order') ?? [];

    final rawZones = p.getString('ph4_zones');
    if (rawZones != null && rawZones.isNotEmpty) {
      try {
        (jsonDecode(rawZones) as Map).forEach((k, v) {
          _zones[k.toString()] = v.toString();
        });
      } catch (_) {}
    }
    final rawFolders = p.getString('ph4_folders');
    if (rawFolders != null && rawFolders.isNotEmpty) {
      try {
        _folders = (jsonDecode(rawFolders) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (_) {}
    }
    final rawDigits = p.getString('ph4_digits');
    if (rawDigits != null && rawDigits.isNotEmpty) {
      try {
        (jsonDecode(rawDigits) as Map).forEach((k, v) {
          _digitShortcuts[k.toString()] = v.toString();
        });
      } catch (_) {}
    }

    await _loadApps();
    await _refreshStatus();
    _startClock();
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setBool('ph4_setup_done', _setupDone);
    await p.setString('ph4_vault_pin', _vaultPin);
    await p.setString('ph4_admin_pin', _adminPin);
    await p.setString('ph4_vault_trig', _vaultTrigger);
    await p.setString('ph4_admin_trig', _adminTrigger);
    await p.setInt('ph4_cols', _cols);
    await p.setInt('ph4_rows', _rows);
    await p.setBool('ph4_use_drawer', _useDrawer);
    await p.setBool('ph4_show_search', _showSearch);
    await p.setString('ph4_page_fx', _pageFx);
    await p.setDouble('ph4_icon_size', _iconSize);
    await p.setString('ph4_icon_shape', _iconShape);
    await p.setBool('ph4_show_labels', _showLabels);
    await p.setDouble('ph4_label_size', _labelSize);
    await p.setBool('ph4_clock_24', _clock24);
    await p.setBool('ph4_show_sec', _showSeconds);
    await p.setBool('ph4_heb_date', _showHebrewDate);
    await p.setBool('ph4_ring_phone', _showPhoneRing);
    await p.setBool('ph4_ring_bt', _showBtRing);
    await p.setBool('ph4_ring_ac', _showAcRing);
    await p.setStringList('ph4_home_order', _homeOrder);
    await p.setString('ph4_zones', jsonEncode(_zones));
    await p.setString('ph4_folders', jsonEncode(_folders));
    await p.setString('ph4_digits', jsonEncode(_digitShortcuts));
  }

  Future<void> _refreshStatus() async {
    try {
      final s = await kHome.invokeMapMethod<String, dynamic>('getStatus');
      if (s != null && mounted) {
        setState(() {
          _phoneBat = (s['battery'] as num?)?.toInt() ?? -1;
          _charging = s['charging'] == true;
          _btConnected = s['btConnected'] == true;
          _btBat = (s['btBattery'] as num?)?.toInt() ?? -1;
          _btName = (s['btName'] ?? '').toString();
          _acKnown = s['acKnown'] == true;
          _acPower = s['acPower'] == true;
          _acRoom = (s['acRoom'] ?? 'מזגן').toString();
          _acTemp = (s['acTemp'] as num?)?.toInt() ?? 23;
          _acMode = (s['acMode'] ?? 'cool').toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _loadApps() async {
    try {
      final raw = await kHome.invokeListMethod<dynamic>('getApps') ?? [];
      final out = <Map<String, dynamic>>[];
      final iconMap = <String, Uint8List>{};
      for (final item in raw) {
        final m = Map<String, dynamic>.from(item as Map);
        final pkg = (m['pkg'] ?? '').toString();
        if (pkg.isEmpty || pkg == 'com.qin.phonehome') continue;
        final b64 = (m['icon'] ?? '').toString();
        if (b64.isNotEmpty) {
          try {
            iconMap[pkg] = base64Decode(b64);
          } catch (_) {}
        }
        out.add({'pkg': pkg, 'label': (m['label'] ?? pkg).toString()});
        if (!_zones.containsKey(pkg)) {
          _zones[pkg] = _useDrawer ? 'drawer' : 'home';
          if (!_useDrawer && !_homeOrder.contains(pkg)) _homeOrder.add(pkg);
        }
      }
      out.sort((a, b) => a['label']
          .toString()
          .toLowerCase()
          .compareTo(b['label'].toString().toLowerCase()));
      if (mounted) {
        setState(() {
          _apps = out;
          _icons = iconMap;
        });
      }
    } catch (_) {}
  }

  String _hebrewDateText(DateTime dt) {
    final g = DateTime.utc(dt.year, dt.month, dt.day);
    final jd = (g.millisecondsSinceEpoch / 86400000).floor() + 2440588;
    bool isLeap(int y) => ((7 * y + 1) % 19) < 7;
    int monthsElapsed(int y) => (235 * y - 234) ~/ 19;
    int partsElapsed(int y) => 204 + 793 * (monthsElapsed(y) % 1080);
    int hoursElapsed(int y) =>
        11 + 12 * monthsElapsed(y) + (793 * (monthsElapsed(y) ~/ 1080)) + (partsElapsed(y) ~/ 1080);
    int dayOfYearStart(int y) => 1 + 29 * monthsElapsed(y) + (hoursElapsed(y) ~/ 24);
    int roshHashanah(int y) {
      final d = dayOfYearStart(y);
      final p = partsElapsed(y) % 1080;
      final h = hoursElapsed(y) % 24;
      var alt = d;
      if (p >= 19440 ||
          (d % 7 == 2 && p >= 9924 && !isLeap(y)) ||
          (d % 7 == 1 && p >= 16789 && isLeap(y - 1))) {
        alt += 1;
      }
      if (alt % 7 == 0 || alt % 7 == 3 || alt % 7 == 5) alt += 1;
      if (h < 0) return alt;
      return alt;
    }

    final rel = jd - 347997;
    var hy = dt.year + 3760;
    while (roshHashanah(hy + 1) <= rel) {
      hy++;
    }
    while (roshHashanah(hy) > rel) {
      hy--;
    }
    final yearLen = roshHashanah(hy + 1) - roshHashanah(hy);
    final rem = yearLen % 10;
    final cheshvanLen = rem == 5 ? 30 : 29;
    final kislevLen = rem == 3 ? 29 : 30;
    final months = <MapEntry<String, int>>[
      const MapEntry('תשרי', 30),
      MapEntry('חשוון', cheshvanLen),
      MapEntry('כסלו', kislevLen),
      const MapEntry('טבת', 29),
      const MapEntry('שבט', 30),
      if (isLeap(hy)) const MapEntry('אדר א׳', 30),
      MapEntry(isLeap(hy) ? 'אדר ב׳' : 'אדר', 29),
      const MapEntry('ניסן', 30),
      const MapEntry('אייר', 29),
      const MapEntry('סיוון', 30),
      const MapEntry('תמוז', 29),
      const MapEntry('אב', 30),
      const MapEntry('אלול', 29),
    ];
    var day = rel - roshHashanah(hy) + 1;
    var mName = 'תשרי';
    for (final m in months) {
      if (day <= m.value) {
        mName = m.key;
        break;
      }
      day -= m.value;
    }
    const hebDays = [
      '',
      'א׳',
      'ב׳',
      'ג׳',
      'ד׳',
      'ה׳',
      'ו׳',
      'ז׳',
      'ח׳',
      'ט׳',
      'י׳',
      'י״א',
      'י״ב',
      'י״ג',
      'י״ד',
      'ט״ו',
      'ט״ז',
      'י״ז',
      'י״ח',
      'י״ט',
      'כ׳',
      'כ״א',
      'כ״ב',
      'כ״ג',
      'כ״ד',
      'כ״ה',
      'כ״ו',
      'כ״ז',
      'כ״ח',
      'כ״ט',
      'ל׳',
    ];
    return '${day < hebDays.length ? hebDays[day] : '$day'} ב$mName';
  }
  Future<void> _promptSecret(String target) async {
    final expected = target == 'vault' ? _vaultPin : _adminPin;
    if (expected.isNotEmpty) {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF0B1222),
            title: const Text('אימות'),
            content: TextField(
              controller: ctrl,
              obscureText: true,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'קוד',
                filled: true,
                fillColor: Color(0xFF04070D),
              ),
              onSubmitted: (v) => Navigator.pop(ctx, v.trim() == expected),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('ביטול'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(ctx, ctrl.text.trim() == expected),
                child: const Text('אישור'),
              ),
            ],
          ),
        ),
      );
      ctrl.dispose();
      if (ok != true) return;
    }
    if (mounted) setState(() => _view = target);
  }

  void _onKey(KeyEvent ev) {
    if (ev is! KeyDownEvent) return;
    final ctrl = _view == 'drawer' ? _drawerCtrl : _pageCtrl;
    if (_view == 'home' || _view == 'drawer') {
      if (ev.logicalKey == LogicalKeyboardKey.arrowLeft && ctrl.hasClients) {
        ctrl.nextPage(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
        return;
      }
      if (ev.logicalKey == LogicalKeyboardKey.arrowRight && ctrl.hasClients) {
        ctrl.previousPage(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
        return;
      }
    }
    final ch = ev.character ?? '';
    if (RegExp(r'^[0-9*#]$').hasMatch(ch)) {
      _keyBuf += ch;
      if (_keyBuf.length > 6) _keyBuf = _keyBuf.substring(_keyBuf.length - 6);
      if (_vaultTrigger == 'keypad' && _keyBuf.endsWith('*#11')) {
        _keyBuf = '';
        unawaited(_promptSecret('vault'));
        return;
      }
      if (_adminTrigger == 'keypad' && _keyBuf.endsWith('*#22')) {
        _keyBuf = '';
        unawaited(_promptSecret('admin'));
        return;
      }
      if (_view == 'home' &&
          RegExp(r'^[1-9]$').hasMatch(ch) &&
          _digitShortcuts[ch]?.isNotEmpty == true) {
        kHome.invokeMethod('launchApp', {'pkg': _digitShortcuts[ch]!});
      }
    }
  }

  Widget _styledIcon(String pkg) {
    final bytes = _icons[pkg];
    final radius = _iconShape == 'circle'
        ? _iconSize * 0.5
        : (_iconShape == 'squircle' ? _iconSize * 0.34 : 4.0);
    final raw = bytes != null
        ? Image.memory(
            bytes,
            width: _iconSize,
            height: _iconSize,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          )
        : Container(
            width: _iconSize,
            height: _iconSize,
            color: const Color(0xFF172238),
            child: Icon(
              Icons.apps_rounded,
              size: _iconSize * 0.54,
              color: const Color(0xFF38BDF8),
            ),
          );
    if (_iconShape == 'raw') return raw;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: raw);
  }

  Widget _pageTransitionWrapper(PageController ctrl, int index, Widget child) {
    if (_pageFx == 'slide') return child;
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, c) {
        final page = ctrl.hasClients && ctrl.position.haveDimensions
            ? (ctrl.page ?? index.toDouble())
            : index.toDouble();
        final delta = (page - index).abs().clamp(0.0, 1.0);
        if (_pageFx == 'fade') {
          return Opacity(opacity: 1.0 - delta * 0.65, child: c);
        }
        return Transform.scale(
          scale: 1.0 - delta * 0.10,
          child: Opacity(opacity: 1.0 - delta * 0.35, child: c),
        );
      },
      child: child,
    );
  }

  List<Map<String, dynamic>> _homeEntries() {
    final entries = <Map<String, dynamic>>[];
    for (final f in _folders) {
      entries.add({
        'type': 'folder',
        'id': f['id'].toString(),
        'label': f['name'].toString(),
        'pkgs': ((f['pkgs'] as List?) ?? []).map((e) => e.toString()).toList(),
      });
    }
    final inFolders = <String>{};
    for (final f in _folders) {
      for (final p in (f['pkgs'] as List? ?? [])) {
        inFolders.add(p.toString());
      }
    }
    for (final pkg in _homeOrder) {
      if (_zones[pkg] != 'home' || inFolders.contains(pkg)) continue;
      final hit = _apps.where((a) => a['pkg'] == pkg).toList();
      if (hit.isNotEmpty) {
        entries.add({
          'type': 'app',
          'pkg': pkg,
          'label': hit.first['label'].toString(),
        });
      }
    }
    return entries;
  }

  Widget _entryTile(Map<String, dynamic> entry) {
    if (entry['type'] == 'folder') {
      final pkgs = (entry['pkgs'] as List).cast<String>();
      return _KeyTile(
        radius: 18,
        onTap: () => setState(() => _openFolderId = entry['id'].toString()),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: _iconSize,
              height: _iconSize,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xC8101829),
                borderRadius: BorderRadius.circular(_iconSize * 0.32),
                border: Border.all(color: const Color(0x3338BDF8)),
              ),
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
                physics: const NeverScrollableScrollPhysics(),
                children: pkgs.take(4).map((p) {
                  final b = _icons[p];
                  return b != null
                      ? Image.memory(b, fit: BoxFit.cover)
                      : const ColoredBox(color: Color(0xFF334155));
                }).toList(),
              ),
            ),
            if (_showLabels) ...[
              const SizedBox(height: 4),
              Text(
                entry['label'].toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: _labelSize),
              ),
            ],
          ],
        ),
      );
    }
    final pkg = entry['pkg'].toString();
    return _KeyTile(
      radius: 18,
      onTap: () => kHome.invokeMethod('launchApp', {'pkg': pkg}),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _styledIcon(pkg),
          if (_showLabels) ...[
            const SizedBox(height: 4),
            Text(
              entry['label'].toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: _labelSize),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dots(int count, int active) {
    if (count <= 1) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          count,
          (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == active ? 14 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == active
                  ? const Color(0xFF38BDF8)
                  : const Color(0x44FFFFFF),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeView() {
    final hourRaw =
        _clock24 ? _now.hour : (_now.hour % 12 == 0 ? 12 : _now.hour % 12);
    final hh = hourRaw.toString().padLeft(2, '0');
    final mm = _now.minute.toString().padLeft(2, '0');
    final ss = _now.second.toString().padLeft(2, '0');
    final timeStr = _showSeconds ? '$hh:$mm:$ss' : '$hh:$mm';
    final dd = _now.day.toString().padLeft(2, '0');
    final mo = _now.month.toString().padLeft(2, '0');
    final dateLine = _showHebrewDate
        ? 'יום ${_weekdays[_now.weekday]} • ${_hebrewDateText(_now)} • $dd.$mo'
        : 'יום ${_weekdays[_now.weekday]}, $dd.$mo.${_now.year}';

    final hasRings = _showPhoneRing || _showBtRing || _showAcRing;
    final entries = _homeEntries();
    final perPage = _cols * _rows;
    final extraPages = (entries.length / perPage).ceil();
    final totalPages = 1 + extraPages;

    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: totalPages,
                onPageChanged: (i) => setState(() => _curPage = i),
                itemBuilder: (_, pageIdx) {
                  if (pageIdx == 0) {
                    return _pageTransitionWrapper(
                      _pageCtrl,
                      0,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                timeStr,
                                style: TextStyle(
                                  fontSize: _showSeconds ? 42 : 52,
                                  fontWeight: FontWeight.w300,
                                  height: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dateLine,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFFDCE7F5),
                              ),
                            ),
                            if (hasRings) ...[
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xC8101829),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                      color: const Color(0x22FFFFFF)),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    if (_showPhoneRing)
                                      OneUiRing(
                                        percent: _phoneBat,
                                        active: true,
                                        icon: _charging
                                            ? Icons.bolt_rounded
                                            : Icons.smartphone_rounded,
                                        title: 'טלפון',
                                        subtitle: _phoneBat >= 0
                                            ? (_charging
                                                ? 'טוען $_phoneBat%'
                                                : '$_phoneBat%')
                                            : '—',
                                        color: _charging
                                            ? const Color(0xFF34D399)
                                            : const Color(0xFF10B981),
                                      ),
                                    if (_showBtRing)
                                      OneUiRing(
                                        percent: _btBat,
                                        active: _btConnected,
                                        icon: Icons.headphones_rounded,
                                        title: _btName.isNotEmpty
                                            ? _btName
                                            : 'אוזניות',
                                        subtitle: !_btConnected
                                            ? 'מנותק'
                                            : (_btBat >= 0
                                                ? '$_btBat%'
                                                : 'מחובר'),
                                        color: const Color(0xFF38BDF8),
                                      ),
                                    if (_showAcRing)
                                      _KeyTile(
                                        radius: 16,
                                        onTap: () => kHome.invokeMethod(
                                          'launchApp',
                                          {'pkg': 'com.qin.phoneair'},
                                        ),
                                        child: OneUiRing(
                                          percent: _acPower ? 100 : 0,
                                          active: _acKnown && _acPower,
                                          icon: _acMode == 'heat'
                                              ? Icons
                                                  .local_fire_department_rounded
                                              : Icons.ac_unit_rounded,
                                          title: _acKnown ? _acRoom : 'מזגן',
                                          subtitle: !_acKnown
                                              ? 'שלט'
                                              : (_acPower
                                                  ? '$_acTemp°'
                                                  : 'כבוי'),
                                          color: _acMode == 'heat'
                                              ? const Color(0xFFFF5A36)
                                              : const Color(0xFF38BDF8),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }
                  final start = (pageIdx - 1) * perPage;
                  final slice = entries.skip(start).take(perPage).toList();
                  return _pageTransitionWrapper(
                    _pageCtrl,
                    pageIdx,
                    GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                      itemCount: slice.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: _cols,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.90,
                      ),
                      itemBuilder: (_, i) => _entryTile(slice[i]),
                    ),
                  );
                },
              ),
            ),
            _dots(totalPages, _curPage),
          ],
        ),
        if (_openFolderId != null) _buildFolderOverlay(),
      ],
    );
  }
  Widget _buildFolderOverlay() {
    final folder = _folders.firstWhere(
      (f) => f['id'].toString() == _openFolderId,
      orElse: () => {'name': 'תיקייה', 'pkgs': <String>[]},
    );
    final pkgs =
        ((folder['pkgs'] as List?) ?? []).map((e) => e.toString()).toList();
    return ColoredBox(
      color: const Color(0xCC04070D),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(18),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1729),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x4438BDF8)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      folder['name'].toString(),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _openFolderId = null),
                  ),
                ],
              ),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: pkgs.map((p) {
                  final match = _apps.where((a) => a['pkg'] == p).toList();
                  final label =
                      match.isNotEmpty ? match.first['label'].toString() : p;
                  return _entryTile(
                    {'type': 'app', 'pkg': p, 'label': label},
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerView() {
    final q = _query.trim().toLowerCase();
    final filtered = _apps.where((a) {
      final pkg = a['pkg'].toString();
      final z = _zones[pkg] ?? 'drawer';
      if (z == 'vault' || z == 'hidden') return false;
      if (q.isNotEmpty &&
          !a['label'].toString().toLowerCase().contains(q) &&
          !pkg.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
    final perPage = _cols * _rows;
    final pagesCount = max(1, (filtered.length / perPage).ceil());

    return Column(
      children: [
        if (_showSearch)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() {
                _query = v;
                _curDrawerPage = 0;
              }),
              decoration: InputDecoration(
                hintText: 'חיפוש יישום...',
                isDense: true,
                filled: true,
                fillColor: const Color(0xC8101829),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        Expanded(
          child: PageView.builder(
            controller: _drawerCtrl,
            itemCount: pagesCount,
            onPageChanged: (i) => setState(() => _curDrawerPage = i),
            itemBuilder: (_, idx) {
              final slice = filtered.skip(idx * perPage).take(perPage).toList();
              return GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                itemCount: slice.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _cols,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.90,
                ),
                itemBuilder: (_, i) => _entryTile({
                  'type': 'app',
                  'pkg': slice[i]['pkg'],
                  'label': slice[i]['label'],
                }),
              );
            },
          ),
        ),
        _dots(pagesCount, _curDrawerPage),
      ],
    );
  }

  Widget _section(String title, String help, Widget child) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xC80D1424),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x20FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(help,
              style: const TextStyle(
                  fontSize: 11, color: Color(0xFF94A3B8), height: 1.35)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _chips(String cur, List<Map<String, String>> items,
      ValueChanged<String> onSelect) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: items
          .map((it) => ChoiceChip(
                label: Text(it['label']!, style: const TextStyle(fontSize: 11)),
                selected: cur == it['id'],
                onSelected: (_) => onSelect(it['id']!),
              ))
          .toList(),
    );
  }

  Widget _buildSetup() {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text('הגדרה ראשונית',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text(
              'במסך הבית עצמו לא יופיע שום כפתור לכספת או להגדרות — הכול נפתח רק בפעולה שתבחר כאן.',
              style: TextStyle(fontSize: 11.8, color: Color(0xFFCBD5E1)),
            ),
            const SizedBox(height: 10),
            _section(
              'קודי גישה נפרדים',
              'אפשר לקבוע קוד שונה לכספת ולהגדרות, או להשאיר ריק לכניסה מיידית.',
              Column(
                children: [
                  TextField(
                    controller: _vaultPinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        hintText: 'קוד לכספת', isDense: true),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _adminPinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        hintText: 'קוד להגדרות מסך הבית', isDense: true),
                  ),
                ],
              ),
            ),
            _section(
              'פעולת פתיחה לכספת',
              'המחווה שתפתח בשקט את חלונית האימות של הכספת.',
              _chips(
                _vaultTrigger,
                const [
                  {'id': 'three_right', 'label': '3 אצבעות ימינה'},
                  {'id': 'shake', 'label': 'ניעור'},
                  {'id': 'keypad', 'label': 'מקשים *#11'},
                ],
                (v) => setState(() => _vaultTrigger = v),
              ),
            ),
            _section(
              'פעולת פתיחה להגדרות',
              'המחווה שתפתח את מסך השליטה המלא.',
              _chips(
                _adminTrigger,
                const [
                  {'id': 'three_left', 'label': '3 אצבעות שמאלה'},
                  {'id': 'shake', 'label': 'ניעור'},
                  {'id': 'keypad', 'label': 'מקשים *#22'},
                ],
                (v) => setState(() => _adminTrigger = v),
              ),
            ),
            FilledButton(
              onPressed: () async {
                _vaultPin = _vaultPinCtrl.text.trim();
                _adminPin = _adminPinCtrl.text.trim();
                _setupDone = true;
                await _save();
                if (mounted) setState(() {});
              },
              child: const Text('שמור והפעל'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVaultView() {
    final items =
        _apps.where((a) => _zones[a['pkg'].toString()] == 'vault').toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('יישומים שמורים',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ),
            TextButton(
              onPressed: () => setState(() => _view = 'home'),
              child: const Text('סגור'),
            ),
          ],
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _cols,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemBuilder: (_, i) => _entryTile({
            'type': 'app',
            'pkg': items[i]['pkg'],
            'label': items[i]['label'],
          }),
        ),
      ],
    );
  }

  Widget _buildAdminView() {
    const zoneNames = {
      'home': 'בית',
      'drawer': 'מגירה',
      'vault': 'כספת',
      'hidden': 'מוסתר',
    };
    const cycle = ['home', 'drawer', 'vault', 'hidden'];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('הגדרות מסך הבית',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ),
            TextButton(
              onPressed: () => setState(() => _view = 'home'),
              child: const Text('סגור'),
            ),
          ],
        ),
        _section(
          'מערכת וברירת מחדל',
          'קובע את Phone Home כלאונצ׳ר הראשי של המכשיר.',
          FilledButton.tonal(
            onPressed: () => kHome.invokeMethod('openHomeChooser'),
            child: const Text('בחר מסך בית ראשי'),
          ),
        ),
        _section(
          'מבנה ועמודים אופקיים',
          'שליטה ברשת העמודות והשורות בכל עמוד, מגירה נפרדת, חיפוש ואפקט החלקה.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _chips(
                '$_cols',
                const [
                  {'id': '2', 'label': '2 עמודות'},
                  {'id': '3', 'label': '3 עמודות'},
                  {'id': '4', 'label': '4 עמודות'},
                ],
                (v) {
                  _cols = int.parse(v);
                  unawaited(_save());
                  setState(() {});
                },
              ),
              const SizedBox(height: 6),
              _chips(
                '$_rows',
                const [
                  {'id': '2', 'label': '2 שורות'},
                  {'id': '3', 'label': '3 שורות'},
                  {'id': '4', 'label': '4 שורות'},
                ],
                (v) {
                  _rows = int.parse(v);
                  unawaited(_save());
                  setState(() {});
                },
              ),
              const SizedBox(height: 6),
              _chips(
                _pageFx,
                const [
                  {'id': 'slide', 'label': 'החלקה רגילה'},
                  {'id': 'depth', 'label': 'עומק'},
                  {'id': 'fade', 'label': 'התפוגגות'},
                ],
                (v) {
                  _pageFx = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('מגירת יישומים אופקית נפרדת (החלקה למעלה)',
                    style: TextStyle(fontSize: 12.2)),
                value: _useDrawer,
                onChanged: (v) {
                  _useDrawer = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('שורת חיפוש במגירה',
                    style: TextStyle(fontSize: 12.2)),
                value: _showSearch,
                onChanged: (v) {
                  _showSearch = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
            ],
          ),
        ),
        _section(
          'אייקונים וטקסט',
          'בחירת צורת האייקון, גודל, הצגת שמות וגודל גופן.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _chips(
                _iconShape,
                const [
                  {'id': 'squircle', 'label': 'מעוגל One UI'},
                  {'id': 'circle', 'label': 'עיגול'},
                  {'id': 'raw', 'label': 'ללא מסגרת'},
                ],
                (v) {
                  _iconShape = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              Slider(
                min: 28,
                max: 54,
                value: _iconSize,
                onChanged: (v) => setState(() => _iconSize = v),
                onChangeEnd: (_) => unawaited(_save()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('הצגת שם מתחת לאייקון',
                    style: TextStyle(fontSize: 12.2)),
                value: _showLabels,
                onChanged: (v) {
                  _showLabels = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              Slider(
                min: 9,
                max: 14,
                value: _labelSize,
                onChanged: (v) => setState(() => _labelSize = v),
                onChangeEnd: (_) => unawaited(_save()),
              ),
            ],
          ),
        ),
        _section(
          'שעון ולוח בקרה',
          'בחירת תצוגת השעון, תאריך עברי ואילו טבעות מצב יופיעו בעמוד הראשי.',
          Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('שעון 24 שעות',
                    style: TextStyle(fontSize: 12.2)),
                value: _clock24,
                onChanged: (v) {
                  _clock24 = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('הצגת שניות',
                    style: TextStyle(fontSize: 12.2)),
                value: _showSeconds,
                onChanged: (v) {
                  _showSeconds = v;
                  _startClock();
                  unawaited(_save());
                  setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('הצגת תאריך עברי',
                    style: TextStyle(fontSize: 12.2)),
                value: _showHebrewDate,
                onChanged: (v) {
                  _showHebrewDate = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('טבעת סוללת טלפון',
                    style: TextStyle(fontSize: 12.2)),
                value: _showPhoneRing,
                onChanged: (v) {
                  _showPhoneRing = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('טבעת אוזניות Bluetooth',
                    style: TextStyle(fontSize: 12.2)),
                value: _showBtRing,
                onChanged: (v) {
                  _showBtRing = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('טבעת מזגן Phone Air',
                    style: TextStyle(fontSize: 12.2)),
                value: _showAcRing,
                onChanged: (v) {
                  _showAcRing = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
            ],
          ),
        ),
        _section(
          'תיקיות בעמודי מסך הבית',
          'יוצר תיקייה שמופיעה כאייקון אחד בעמודי האפליקציות.',
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _folderNameCtrl,
                  decoration: const InputDecoration(
                      hintText: 'שם תיקייה חדשה', isDense: true),
                ),
              ),
              const SizedBox(width: 6),
              FilledButton.tonal(
                onPressed: () {
                  final n = _folderNameCtrl.text.trim();
                  if (n.isEmpty) return;
                  _folderNameCtrl.clear();
                  _folders.add({
                    'id': DateTime.now().millisecondsSinceEpoch.toString(),
                    'name': n,
                    'pkgs': <String>[],
                  });
                  unawaited(_save());
                  setState(() {});
                },
                child: const Text('צור'),
              ),
            ],
          ),
        ),
        _section(
          'אבטחה, מחוות וקודי גישה',
          'קודים נפרדים לכספת ולהגדרות ובחירת פעולת הפתיחה של כל אחד.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _vaultPinCtrl,
                keyboardType: TextInputType.number,
                onChanged: (v) {
                  _vaultPin = v.trim();
                  unawaited(_save());
                },
                decoration:
                    const InputDecoration(hintText: 'קוד כספת', isDense: true),
              ),
              const SizedBox(height: 6),
              _chips(
                _vaultTrigger,
                const [
                  {'id': 'three_right', 'label': '3 אצבעות ימינה'},
                  {'id': 'shake', 'label': 'ניעור'},
                  {'id': 'keypad', 'label': 'מקשים *#11'},
                ],
                (v) {
                  _vaultTrigger = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _adminPinCtrl,
                keyboardType: TextInputType.number,
                onChanged: (v) {
                  _adminPin = v.trim();
                  unawaited(_save());
                },
                decoration:
                    const InputDecoration(hintText: 'קוד הגדרות', isDense: true),
              ),
              const SizedBox(height: 6),
              _chips(
                _adminTrigger,
                const [
                  {'id': 'three_left', 'label': '3 אצבעות שמאלה'},
                  {'id': 'shake', 'label': 'ניעור'},
                  {'id': 'keypad', 'label': 'מקשים *#22'},
                ],
                (v) {
                  _adminTrigger = v;
                  unawaited(_save());
                  setState(() {});
                },
              ),
            ],
          ),
        ),
        _section(
          'יישומים, סדר, תיקיות וקיצורי ספרות 1–9',
          'לחיצה על התגית מחליפה אזור; בספרה ניתן להצמיד פתיחה מהירה מהמקלדת.',
          Column(
            children: _apps.map((a) {
              final pkg = a['pkg'].toString();
              final z = _zones[pkg] ?? 'drawer';
              final assignedDigit = _digitShortcuts.entries
                  .where((e) => e.value == pkg)
                  .map((e) => e.key)
                  .firstOrNull;
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        a['label'].toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    if (_folders.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.folder_outlined, size: 16),
                        onPressed: () {
                          final list = (_folders.first['pkgs'] as List);
                          if (list.contains(pkg)) {
                            list.remove(pkg);
                          } else {
                            list.add(pkg);
                          }
                          unawaited(_save());
                          setState(() {});
                        },
                      ),
                    ActionChip(
                      label: Text(
                        assignedDigit != null ? '#$assignedDigit' : 'ספרה',
                        style: const TextStyle(fontSize: 10),
                      ),
                      onPressed: () {
                        _digitShortcuts.removeWhere((_, v) => v == pkg);
                        final nextDigit = assignedDigit == null
                            ? 1
                            : ((int.parse(assignedDigit) + 1) % 10);
                        if (nextDigit > 0) {
                          _digitShortcuts['$nextDigit'] = pkg;
                        }
                        unawaited(_save());
                        setState(() {});
                      },
                    ),
                    const SizedBox(width: 4),
                    ActionChip(
                      label: Text(
                        zoneNames[z] ?? 'מגירה',
                        style: const TextStyle(fontSize: 10),
                      ),
                      onPressed: () {
                        final next =
                            cycle[(cycle.indexOf(z) + 1) % cycle.length];
                        _zones[pkg] = next;
                        if (next == 'home' && !_homeOrder.contains(pkg)) {
                          _homeOrder.add(pkg);
                        } else if (next != 'home') {
                          _homeOrder.remove(pkg);
                        }
                        unawaited(_save());
                        setState(() {});
                      },
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_setupDone) return _buildSetup();

    Widget screen;
    switch (_view) {
      case 'drawer':
        screen = _buildDrawerView();
        break;
      case 'vault':
        screen = _buildVaultView();
        break;
      case 'admin':
        screen = _buildAdminView();
        break;
      default:
        screen = _buildHomeView();
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_openFolderId != null) {
            setState(() => _openFolderId = null);
          } else if (_view != 'home') {
            setState(() => _view = 'home');
          } else if (_curPage != 0 && _pageCtrl.hasClients) {
            _pageCtrl.animateToPage(
              0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            );
          }
        }
      },
      child: KeyboardListener(
        focusNode: _keyFocus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Listener(
          onPointerDown: (e) {
            _pointers[e.pointer] = e.position;
            if (_pointers.length == 1) {
              _singleStartY = e.position.dy;
            } else if (_pointers.length == 3) {
              _threeSwipe = true;
              _startX = _pointers.values
                      .map((p) => p.dx)
                      .reduce((a, b) => a + b) /
                  3.0;
            }
          },
          onPointerMove: (e) {
            _pointers[e.pointer] = e.position;
            if (_threeSwipe && _pointers.length >= 3) {
              final curX = _pointers.values
                      .map((p) => p.dx)
                      .reduce((a, b) => a + b) /
                  _pointers.length;
              final dx = curX - _startX;
              if (dx.abs() > 70) {
                _threeSwipe = false;
                if (dx > 0) {
                  if (_vaultTrigger == 'three_right') {
                    unawaited(_promptSecret('vault'));
                  }
                  if (_adminTrigger == 'three_right') {
                    unawaited(_promptSecret('admin'));
                  }
                } else {
                  if (_vaultTrigger == 'three_left') {
                    unawaited(_promptSecret('vault'));
                  }
                  if (_adminTrigger == 'three_left') {
                    unawaited(_promptSecret('admin'));
                  }
                }
              }
            }
          },
          onPointerUp: (e) {
            final wasSingle = _pointers.length == 1 && !_threeSwipe;
            final dy = e.position.dy - _singleStartY;
            _pointers.remove(e.pointer);
            if (_pointers.length < 3) _threeSwipe = false;
            if (wasSingle && _useDrawer && _view == 'home' && dy < -85) {
              setState(() => _view = 'drawer');
            } else if (wasSingle && _view == 'drawer' && dy > 95) {
              setState(() => _view = 'home');
            }
          },
          child: Scaffold(
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0B1F3A),
                    Color(0xFF050A14),
                    Color(0xFF04070D),
                  ],
                ),
              ),
              child: SafeArea(child: screen),
            ),
          ),
        ),
      ),
    );
  }
}
