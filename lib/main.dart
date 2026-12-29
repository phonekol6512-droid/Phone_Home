import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const MethodChannel kHome = MethodChannel('com.qin.phonehome/launcher');
final String kPhoneKolSite = 'https://' + 'phonekol' + '.' + 'onrender' + '.com';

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

class _GlowTile extends StatefulWidget {
  final Widget child;
  final VoidCallback onActivate;
  final VoidCallback? onLongPress;
  final double radius;
  final EdgeInsetsGeometry? margin;

  const _GlowTile({
    required this.child,
    required this.onActivate,
    this.onLongPress,
    this.radius = 16,
    this.margin,
  });

  @override
  State<_GlowTile> createState() => _GlowTileState();
}

class _GlowTileState extends State<_GlowTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) {
        if (_focused != f) setState(() => _focused = f);
      },
      onKeyEvent: (node, ev) {
        if (ev is KeyDownEvent &&
            (ev.logicalKey == LogicalKeyboardKey.enter ||
                ev.logicalKey == LogicalKeyboardKey.numpadEnter ||
                ev.logicalKey == LogicalKeyboardKey.select ||
                ev.logicalKey == LogicalKeyboardKey.space)) {
          widget.onActivate();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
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
            splashColor: const Color(0x1838BDF8),
            borderRadius: BorderRadius.circular(widget.radius),
            onTap: widget.onActivate,
            onLongPress: widget.onLongPress,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class PhoneKolLogo extends StatelessWidget {
  final double size;
  const PhoneKolLogo({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _PhoneKolLogoPainter(),
    );
  }
}

class _PhoneKolLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final s = size.width / 64.0;
    canvas.drawCircle(
      c,
      29 * s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0F1C34), Color(0xFF050912)],
        ).createShader(Rect.fromCircle(center: c, radius: 29 * s)),
    );
    canvas.drawCircle(
      c,
      23 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8 * s
        ..shader = const LinearGradient(
          colors: [Color(0xFF38BDF8), Color(0xFF818CF8)],
        ).createShader(Rect.fromCircle(center: c, radius: 23 * s)),
    );
    const bars = [
      [-11.0, 7.5],
      [-5.5, 13.5],
      [0.0, 17.5],
      [5.5, 13.5],
      [11.0, 7.5],
    ];
    final barPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF818CF8), Color(0xFF38BDF8)],
      ).createShader(Rect.fromCircle(center: c, radius: 18 * s));
    for (final b in bars) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx + b[0] * s, c.dy),
            width: 3.3 * s,
            height: b[1] * 1.9 * s,
          ),
          Radius.circular(2 * s),
        ),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BatteryRingWidget extends StatelessWidget {
  final int percent;
  final bool connected;
  final IconData icon;
  final String label;
  final Color color;

  const BatteryRingWidget({
    super.key,
    required this.percent,
    required this.connected,
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final val = !connected
        ? 0.0
        : (percent >= 0 ? (percent.clamp(0, 100) / 100.0) : 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 52,
          height: 52,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: val),
            duration: const Duration(milliseconds: 520),
            builder: (_, animVal, __) => CustomPaint(
              painter: _RingPainter(
                progress: animVal,
                color: connected ? color : const Color(0xFF334155),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 18,
                  color: connected ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          !connected
              ? '$label: כבוי'
              : (percent >= 0 ? '$percent%' : 'מחובר'),
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..color = const Color(0x28FFFFFF),
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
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
    'יום שני',
    'יום שלישי',
    'יום רביעי',
    'יום חמישי',
    'יום שישי',
    'שבת קודש',
    'יום ראשון',
  ];

  final _searchCtrl = TextEditingController();
  SharedPreferences? _prefs;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  bool _onboarded = false;
  String _pin = '';
  bool _useDrawer = true;
  bool _showSearch = true;
  bool _showDashboard = true;
  bool _animations = true;
  int _gridColumns = 3;
  String _vaultTrigger = 'three_right';
  String _adminTrigger = 'three_left';

  int _phoneBattery = -1;
  bool _btConnected = false;
  int _btBattery = -1;
  String _btName = '';

  bool _acPower = false;
  String _acRoom = 'מזגן';
  int _acTemp = 23;
  String _acMode = 'cool';

  List<Map<String, dynamic>> _apps = [];
  Map<String, Uint8List> _icons = {};
  List<String> _homeOrder = [];
  Map<String, String> _appZone = {};

  int _page = 0;
  String _query = '';
  bool _vaultUnlocked = false;
  bool _adminUnlocked = false;
  String _keyBuffer = '';

  final Map<int, Offset> _pointers = {};
  double _swipeStartX = 0;
  bool _threeActive = false;

  @override
  void initState() {
    super.initState();
    kHome.setMethodCallHandler((call) async {
      if (call.method == 'onShake') {
        if (_vaultTrigger == 'shake') _requestOpenVault();
        if (_adminTrigger == 'shake') _requestOpenAdmin();
      } else if (call.method == 'onStatusChanged') {
        unawaited(_refreshHardware());
      }
    });
    _clockTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (mounted) setState(() => _now = DateTime.now());
      unawaited(_refreshHardware());
    });
    _boot();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    _onboarded = p.getBool('ph2_onboarded') ?? false;
    _pin = p.getString('ph2_pin') ?? '';
    _useDrawer = p.getBool('ph2_use_drawer') ?? true;
    _showSearch = p.getBool('ph2_show_search') ?? true;
    _showDashboard = p.getBool('ph2_show_dash') ?? true;
    _animations = p.getBool('ph2_anims') ?? true;
    _gridColumns = (p.getInt('ph2_cols') ?? 3).clamp(2, 4);
    _vaultTrigger = p.getString('ph2_vault_trig') ?? 'three_right';
    _adminTrigger = p.getString('ph2_admin_trig') ?? 'three_left';
    _homeOrder = p.getStringList('ph2_home_order') ?? [];

    final rawZones = p.getString('ph2_zones');
    if (rawZones != null && rawZones.isNotEmpty) {
      try {
        (jsonDecode(rawZones) as Map).forEach((k, v) {
          _appZone[k.toString()] = v.toString();
        });
      } catch (_) {}
    }

    await _loadApps();
    await _refreshHardware();
    if (mounted) setState(() {});
  }

  Future<void> _saveConfig() async {
    final p = _prefs;
    if (p == null) return;
    await p.setBool('ph2_onboarded', _onboarded);
    await p.setString('ph2_pin', _pin);
    await p.setBool('ph2_use_drawer', _useDrawer);
    await p.setBool('ph2_show_search', _showSearch);
    await p.setBool('ph2_show_dash', _showDashboard);
    await p.setBool('ph2_anims', _animations);
    await p.setInt('ph2_cols', _gridColumns);
    await p.setString('ph2_vault_trig', _vaultTrigger);
    await p.setString('ph2_admin_trig', _adminTrigger);
    await p.setStringList('ph2_home_order', _homeOrder);
    await p.setString('ph2_zones', jsonEncode(_appZone));
  }

  Future<void> _refreshHardware() async {
    try {
      final st = await kHome.invokeMapMethod<String, dynamic>('getStatus');
      if (st != null && mounted) {
        setState(() {
          _phoneBattery = (st['battery'] as num?)?.toInt() ?? -1;
          _btConnected = st['btConnected'] == true;
          _btBattery = (st['btBattery'] as num?)?.toInt() ?? -1;
          _btName = (st['btName'] ?? '').toString();
          _acPower = st['acPower'] == true;
          _acRoom = (st['acRoom'] ?? 'מזגן').toString();
          _acTemp = (st['acTemp'] as num?)?.toInt() ?? 23;
          _acMode = (st['acMode'] ?? 'cool').toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _loadApps() async {
    try {
      final raw = await kHome.invokeListMethod<dynamic>('getApps') ?? [];
      final list = <Map<String, dynamic>>[];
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
        list.add({'pkg': pkg, 'label': (m['label'] ?? pkg).toString()});
        if (!_appZone.containsKey(pkg)) {
          final low = pkg.toLowerCase();
          if (low.contains('aiplayer') || low.contains('phoneair')) {
            _appZone[pkg] = 'home';
            if (!_homeOrder.contains(pkg)) _homeOrder.add(pkg);
          } else {
            _appZone[pkg] = _useDrawer ? 'drawer' : 'home';
            if (!_useDrawer && !_homeOrder.contains(pkg)) _homeOrder.add(pkg);
          }
        }
      }
      list.sort((a, b) => a['label']
          .toString()
          .toLowerCase()
          .compareTo(b['label'].toString().toLowerCase()));
      if (mounted) {
        setState(() {
          _apps = list;
          _icons = iconMap;
        });
      }
    } catch (_) {}
  }

  Future<bool> _verifyPin(String heading) async {
    if (_pin.isEmpty) return true;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF0B1222),
          title: Text(heading),
          content: TextField(
            controller: ctrl,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'הזינו קוד PIN',
              filled: true,
              fillColor: Color(0xFF050912),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('ביטול'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim() == _pin),
              child: const Text('אישור'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    return ok == true;
  }

  Future<void> _requestOpenVault() async {
    if (!await _verifyPin('פתיחת הכספת')) return;
    if (mounted) {
      setState(() {
        _vaultUnlocked = true;
        _page = 2;
      });
    }
  }

  Future<void> _requestOpenAdmin() async {
    if (!await _verifyPin('הגדרות וניהול מסך הבית')) return;
    if (mounted) {
      setState(() {
        _adminUnlocked = true;
        _page = 3;
      });
    }
  }

  void _handleSecretKey(KeyEvent ev) {
    if (ev is! KeyDownEvent) return;
    final ch = ev.character;
    if (ch == null || ch.isEmpty) return;
    if (!RegExp(r'[0-9*#]').hasMatch(ch)) return;
    _keyBuffer = (_keyBuffer + ch);
    if (_keyBuffer.length > 6) {
      _keyBuffer = _keyBuffer.substring(_keyBuffer.length - 6);
    }
    if (_vaultTrigger == 'keypad' && _keyBuffer.endsWith('*#11')) {
      _keyBuffer = '';
      unawaited(_requestOpenVault());
    } else if (_adminTrigger == 'keypad' && _keyBuffer.endsWith('*#22')) {
      _keyBuffer = '';
      unawaited(_requestOpenAdmin());
    }
  }

  void _setZone(String pkg, String zone) {
    _appZone[pkg] = zone;
    if (zone == 'home') {
      if (!_homeOrder.contains(pkg)) _homeOrder.add(pkg);
    } else {
      _homeOrder.remove(pkg);
    }
    unawaited(_saveConfig());
    setState(() {});
  }

  void _moveHomeApp(String pkg, int delta) {
    final idx = _homeOrder.indexOf(pkg);
    if (idx < 0) return;
    final next = (idx + delta).clamp(0, _homeOrder.length - 1);
    if (next == idx) return;
    _homeOrder.removeAt(idx);
    _homeOrder.insert(next, pkg);
    unawaited(_saveConfig());
    setState(() {});
  }

  Widget _pill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    final fg = active ? const Color(0xFF38BDF8) : const Color(0xFFCBD5E1);
    return _GlowTile(
      radius: 13,
      onActivate: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0x2838BDF8) : const Color(0xB8111827),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: active ? const Color(0x8838BDF8) : const Color(0x22FFFFFF),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.2,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBox(String pkg, {double size = 34}) {
    final bytes = _icons[pkg];
    if (bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(Icons.apps_rounded,
          size: size * 0.58, color: const Color(0xFF38BDF8)),
    );
  }

  Widget _buildSetupWizard() {
    final pinCtrl = TextEditingController(text: _pin);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(child: PhoneKolLogo(size: 76)),
            const SizedBox(height: 10),
            const Text(
              'התאמה אישית • Phone Home 2.0',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            const Text(
              'בחרו איך מסך הבית יעבוד — הכול ניתן לשינוי גם אחר כך',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              onChanged: (v) => _pin = v.trim(),
              decoration: const InputDecoration(
                hintText: 'בחרו קוד PIN לכספת ולהגדרות (למשל 1234)',
                filled: true,
                fillColor: Color(0xB80D1321),
              ),
            ),
            SwitchListTile(
              title: const Text('מגירת אפליקציות נפרדת'),
              value: _useDrawer,
              onChanged: (v) => setState(() => _useDrawer = v),
            ),
            SwitchListTile(
              title: const Text('שורת חיפוש מהיר'),
              value: _showSearch,
              onChanged: (v) => setState(() => _showSearch = v),
            ),
            SwitchListTile(
              title: const Text('לוח בקרה חי (טבעות סוללה ומזגן)'),
              value: _showDashboard,
              onChanged: (v) => setState(() => _showDashboard = v),
            ),
            SwitchListTile(
              title: const Text('אנימציות מעבר'),
              value: _animations,
              onChanged: (v) => setState(() => _animations = v),
            ),
            const SizedBox(height: 6),
            const Text('פתיחת הכספת:', style: TextStyle(fontSize: 12.5)),
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _pill(
                  icon: Icons.swipe_right_rounded,
                  label: '3 אצבעות ימינה',
                  active: _vaultTrigger == 'three_right',
                  onTap: () => setState(() => _vaultTrigger = 'three_right'),
                ),
                _pill(
                  icon: Icons.vibration_rounded,
                  label: 'ניעור המכשיר',
                  active: _vaultTrigger == 'shake',
                  onTap: () => setState(() => _vaultTrigger = 'shake'),
                ),
                _pill(
                  icon: Icons.dialpad_rounded,
                  label: 'מקשים *#11',
                  active: _vaultTrigger == 'keypad',
                  onTap: () => setState(() => _vaultTrigger = 'keypad'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text('פתיחת הגדרות מסך הבית:', style: TextStyle(fontSize: 12.5)),
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _pill(
                  icon: Icons.swipe_left_rounded,
                  label: '3 אצבעות שמאלה',
                  active: _adminTrigger == 'three_left',
                  onTap: () => setState(() => _adminTrigger = 'three_left'),
                ),
                _pill(
                  icon: Icons.vibration_rounded,
                  label: 'ניעור המכשיר',
                  active: _adminTrigger == 'shake',
                  onTap: () => setState(() => _adminTrigger = 'shake'),
                ),
                _pill(
                  icon: Icons.dialpad_rounded,
                  label: 'מקשים *#22',
                  active: _adminTrigger == 'keypad',
                  onTap: () => setState(() => _adminTrigger = 'keypad'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Center(
              child: _pill(
                icon: Icons.check_rounded,
                label: 'שמור והפעל מסך בית',
                active: true,
                onTap: () async {
                  _pin = pinCtrl.text.trim();
                  _onboarded = true;
                  await _saveConfig();
                  if (mounted) setState(() {});
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab() {
    final hh = _now.hour.toString().padLeft(2, '0');
    final mm = _now.minute.toString().padLeft(2, '0');
    final dd = _now.day.toString().padLeft(2, '0');
    final mo = _now.month.toString().padLeft(2, '0');
    final homeApps = <Map<String, dynamic>>[];
    for (final pkg in _homeOrder) {
      if (_appZone[pkg] != 'home') continue;
      final found = _apps.where((a) => a['pkg'] == pkg).toList();
      if (found.isNotEmpty) homeApps.add(found.first);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      children: [
        Row(
          children: [
            const PhoneKolLogo(size: 30),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'פוֹן קוֹל • Phone Home',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
              ),
            ),
            _pill(
              icon: Icons.lock_outline_rounded,
              label: 'כספת',
              onTap: _requestOpenVault,
            ),
            const SizedBox(width: 5),
            _pill(
              icon: Icons.tune_rounded,
              label: 'ניהול',
              onTap: _requestOpenAdmin,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            '$hh:$mm',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900),
          ),
        ),
        Text(
          '${_weekdays[_now.weekday]} • $dd/$mo/${_now.year}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12.2, color: Color(0xFFCBD5E1)),
        ),
        if (_showDashboard) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xB80B1222),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x2838BDF8)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                BatteryRingWidget(
                  percent: _phoneBattery,
                  connected: true,
                  icon: Icons.smartphone_rounded,
                  label: 'טלפון',
                  color: const Color(0xFF10B981),
                ),
                BatteryRingWidget(
                  percent: _btBattery,
                  connected: _btConnected,
                  icon: Icons.headphones_rounded,
                  label: _btName.isNotEmpty ? _btName : 'אוזניות',
                  color: const Color(0xFF38BDF8),
                ),
                _GlowTile(
                  radius: 14,
                  onActivate: () => kHome.invokeMethod('launchApp', {
                    'pkg': 'com.qin.phoneair',
                  }),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _acPower
                              ? (_acMode == 'heat'
                                  ? const Color(0x33FF5A36)
                                  : const Color(0x3338BDF8))
                              : const Color(0x22FFFFFF),
                        ),
                        child: Icon(
                          Icons.ac_unit_rounded,
                          size: 20,
                          color: _acPower
                              ? (_acMode == 'heat'
                                  ? const Color(0xFFFF5A36)
                                  : const Color(0xFF38BDF8))
                              : const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _acPower ? '$_acRoom $_acTemp°' : 'מזגן: כבוי',
                        style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: homeApps.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _gridColumns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.94,
          ),
          itemBuilder: (_, idx) {
            final app = homeApps[idx];
            final pkg = app['pkg'].toString();
            return _GlowTile(
              radius: 15,
              onActivate: () => kHome.invokeMethod('launchApp', {'pkg': pkg}),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xB80D1321),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0x22FFFFFF)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _iconBox(pkg, size: 34),
                    const SizedBox(height: 5),
                    Text(
                      app['label'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 10.8, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDrawerTab() {
    final q = _query.trim().toLowerCase();
    final visible = _apps.where((a) {
      final pkg = a['pkg'].toString();
      final zone = _appZone[pkg] ?? 'drawer';
      if (zone == 'vault' || zone == 'hidden') return false;
      if (q.isNotEmpty &&
          !a['label'].toString().toLowerCase().contains(q) &&
          !pkg.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        if (_showSearch)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'חיפוש אפליקציה...',
                isDense: true,
                filled: true,
                fillColor: Color(0xB80D1321),
              ),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            itemCount: visible.length,
            itemBuilder: (_, idx) {
              final app = visible[idx];
              final pkg = app['pkg'].toString();
              return _GlowTile(
                margin: const EdgeInsets.only(bottom: 7),
                radius: 14,
                onActivate: () => kHome.invokeMethod('launchApp', {'pkg': pkg}),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xB80D1321),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      _iconBox(pkg, size: 32),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          app['label'].toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildVaultTab() {
    if (!_vaultUnlocked) {
      return Center(
        child: _pill(
          icon: Icons.lock_open_rounded,
          label: 'הזן קוד לפתיחת הכספת',
          active: true,
          onTap: _requestOpenVault,
        ),
      );
    }
    final vaultApps =
        _apps.where((a) => _appZone[a['pkg'].toString()] == 'vault').toList();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'הכספת הסודית',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ),
            _pill(
              icon: Icons.lock_rounded,
              label: 'נעל וחזור',
              onTap: () => setState(() {
                _vaultUnlocked = false;
                _page = 0;
              }),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (vaultApps.isEmpty)
          const Text(
            'אין אפליקציות בכספת. העבירו אפליקציות לכספת מתוך מסך הניהול.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
          ),
        ...vaultApps.map((app) {
          final pkg = app['pkg'].toString();
          return _GlowTile(
            margin: const EdgeInsets.only(bottom: 7),
            radius: 14,
            onActivate: () => kHome.invokeMethod('launchApp', {'pkg': pkg}),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xB80D1321),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x44818CF8)),
              ),
              child: Row(
                children: [
                  _iconBox(pkg, size: 32),
                  const SizedBox(width: 10),
                  Expanded(child: Text(app['label'].toString())),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAdminTab() {
    if (!_adminUnlocked) {
      return Center(
        child: _pill(
          icon: Icons.admin_panel_settings_rounded,
          label: 'הזן קוד לכניסה לניהול',
          active: true,
          onTap: _requestOpenAdmin,
        ),
      );
    }
    const zoneLabels = {
      'home': 'בית',
      'drawer': 'מגירה',
      'vault': 'כספת',
      'hidden': 'מוסתר',
    };
    const zoneOrder = ['home', 'drawer', 'vault', 'hidden'];

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'שליטה מלאה במסך הבית',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
            _pill(
              icon: Icons.home_rounded,
              label: 'קבע כראשי',
              active: true,
              onTap: () => kHome.invokeMethod('openHomeChooser'),
            ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('מגירת אפליקציות נפרדת'),
          value: _useDrawer,
          onChanged: (v) {
            _useDrawer = v;
            unawaited(_saveConfig());
            setState(() {});
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('שורת חיפוש'),
          value: _showSearch,
          onChanged: (v) {
            _showSearch = v;
            unawaited(_saveConfig());
            setState(() {});
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('לוח בקרה (סוללה, אוזניות ומזגן)'),
          value: _showDashboard,
          onChanged: (v) {
            _showDashboard = v;
            unawaited(_saveConfig());
            setState(() {});
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'מיקום וסדר אפליקציות (בית / מגירה / כספת / מוסתר):',
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF38BDF8)),
        ),
        const SizedBox(height: 6),
        ..._apps.map((app) {
          final pkg = app['pkg'].toString();
          final zone = _appZone[pkg] ?? 'drawer';
          return Container(
            margin: const EdgeInsets.only(bottom: 7),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xB80D1321),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                _iconBox(pkg, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    app['label'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                if (zone == 'home') ...[
                  IconButton(
                    icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                    onPressed: () => _moveHomeApp(pkg, -1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_downward_rounded, size: 16),
                    onPressed: () => _moveHomeApp(pkg, 1),
                  ),
                ],
                _pill(
                  icon: Icons.layers_rounded,
                  label: zoneLabels[zone] ?? 'מגירה',
                  active: zone == 'home' || zone == 'vault',
                  onTap: () {
                    final next =
                        zoneOrder[(zoneOrder.indexOf(zone) + 1) % zoneOrder.length];
                    _setZone(pkg, next);
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_onboarded) return _buildSetupWizard();
    final pages = [
      _buildHomeTab(),
      _buildDrawerTab(),
      _buildVaultTab(),
      _buildAdminTab(),
    ];
    final safePage = _page.clamp(0, pages.length - 1);

    return KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: _handleSecretKey,
      child: Listener(
        onPointerDown: (e) {
          _pointers[e.pointer] = e.position;
          if (_pointers.length == 3) {
            _threeActive = true;
            _swipeStartX = _pointers.values
                    .map((o) => o.dx)
                    .reduce((a, b) => a + b) /
                3.0;
          }
        },
        onPointerMove: (e) {
          _pointers[e.pointer] = e.position;
          if (_threeActive && _pointers.length >= 3) {
            final curX = _pointers.values
                    .map((o) => o.dx)
                    .reduce((a, b) => a + b) /
                _pointers.length;
            final dx = curX - _swipeStartX;
            if (dx.abs() > 75) {
              _threeActive = false;
              if (dx > 0) {
                if (_vaultTrigger == 'three_right') _requestOpenVault();
                if (_adminTrigger == 'three_right') _requestOpenAdmin();
              } else {
                if (_vaultTrigger == 'three_left') _requestOpenVault();
                if (_adminTrigger == 'three_left') _requestOpenAdmin();
              }
            }
          }
        },
        onPointerUp: (e) {
          _pointers.remove(e.pointer);
          if (_pointers.length < 3) _threeActive = false;
        },
        child: Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0D2240),
                  Color(0xFF050A14),
                  Color(0xFF04070D),
                ],
              ),
            ),
            child: SafeArea(
              child: _animations
                  ? AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: KeyedSubtree(
                        key: ValueKey(safePage),
                        child: pages[safePage],
                      ),
                    )
                  : pages[safePage],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              margin: const EdgeInsets.fromLTRB(6, 4, 6, 6),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xE00B111E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x28FFFFFF)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _GlowTile(
                      radius: 12,
                      onActivate: () => setState(() => _page = 0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Icon(
                          Icons.home_rounded,
                          size: 19,
                          color: safePage == 0
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                    ),
                  ),
                  if (_useDrawer)
                    Expanded(
                      child: _GlowTile(
                        radius: 12,
                        onActivate: () => setState(() => _page = 1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Icon(
                            Icons.apps_rounded,
                            size: 19,
                            color: safePage == 1
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFFCBD5E1),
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
}
