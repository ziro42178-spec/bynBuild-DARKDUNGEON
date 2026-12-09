import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'art.dart';
import 'audio.dart';
import 'game.dart';

const teal = Color(0xff35f2c0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  try {
    await Save.load();
  } catch (_) {
    // إذا تعذّر تحميل الحفظ تبدأ اللعبة من جديد
  }
  runApp(const App());
  Sfx.init();
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AppLifecycleListener _life;
  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: Sfx.stopMusic, onShow: Sfx.startMusic);
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'زنزانة الظلام',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: teal, scaffoldBackgroundColor: const Color(0xff07141c)),
        builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Menu(),
      );
}

BoxDecoration panel([Color border = teal]) => BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xee173540), Color(0xee07131a)]),
      border: Border.all(color: border.withValues(alpha: .7), width: 2),
      borderRadius: BorderRadius.circular(14),
      boxShadow: [BoxShadow(color: border.withValues(alpha: .25), blurRadius: 14)],
    );

Widget btn(String text, VoidCallback? onTap, {double width = 220}) => Padding(
      padding: const EdgeInsets.all(5),
      child: Opacity(
        opacity: onTap == null ? .4 : 1,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: width,
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            decoration: panel(),
            child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );

class Menu extends StatefulWidget {
  const Menu({super.key});
  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  /// مربع المرحلة مع القفل
  Widget _tile(int i) {
    final open = i <= Save.unlocked;
    final glow = open ? stages[i].glow : const Color(0xff667278);
    return Expanded(
      child: AspectRatio(
        aspectRatio: 1,
        child: GestureDetector(
          onTap: () {
            if (open) {
              _open(Play(i));
            } else {
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(const SnackBar(content: Text('🔒 أنهِ المرحلة السابقة لفتح هذه المرحلة'), duration: Duration(seconds: 2)));
            }
          },
          child: Container(
            margin: const EdgeInsets.all(7),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(stages[i].wall, glow, open ? .25 : 0)!, const Color(0xf0050d12)]),
              border: Border.all(color: glow, width: 3),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [BoxShadow(color: glow.withValues(alpha: open ? .55 : .15), blurRadius: 14)],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('المرحلة ${i + 1}', style: const TextStyle(fontSize: 14, color: Colors.white70)),
                Icon(open ? (i < Save.unlocked ? Icons.check_circle : (i == 3 ? Icons.whatshot : Icons.castle)) : Icons.lock,
                    size: 44, color: open ? glow : const Color(0xffd0a94c)),
                Text(stages[i].name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: CustomPaint(
          painter: CastlePainter(),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(children: [
                    const Text('DARK DUNGEON', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 5, color: teal, shadows: [Shadow(color: teal, blurRadius: 24), Shadow(color: Colors.black, offset: Offset(2, 3))])),
                    const Text('زنزانة الظلام', style: TextStyle(fontSize: 19, color: Colors.white)),
                    Text('🪙 ${Save.coins}    💎 ${Save.gems}    ⭐ المستوى ${Save.level}'),
                    const SizedBox(height: 8),
                    Row(children: [for (var i = 0; i < stages.length; i++) _tile(i)]),
                    const SizedBox(height: 8),
                    Wrap(alignment: WrapAlignment.center, children: [
                      btn('⚒ التطوير والقدرات', () => _open(const Shop())),
                      btn(Sfx.enabled ? '🔊 الصوت يعمل' : '🔇 الصوت متوقف', () {
                        setState(() => Sfx.enabled = !Sfx.enabled);
                        Sfx.enabled ? Sfx.startMusic() : Sfx.stopMusic();
                        Save.store();
                      }),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

class Shop extends StatefulWidget {
  const Shop({super.key});
  @override
  State<Shop> createState() => _ShopState();
}

class _ShopState extends State<Shop> {
  void _buy(VoidCallback apply) {
    setState(() {
      apply();
    });
    Save.store();
    Sfx.play('coin');
  }

  Widget _row(String title, String info, String action, VoidCallback? onTap) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: panel(),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(info, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ),
          btn(action, onTap, width: 140),
        ]),
      );

  Widget _upgrade(String name, String info, int lvl, VoidCallback apply) {
    final cost = 60 + lvl * 70, max = lvl >= 8;
    return _row('$name  ($lvl/8)', info, max ? 'الحد الأقصى' : '🪙 $cost', !max && Save.coins >= cost
        ? () => _buy(() {
              Save.coins -= cost;
              apply();
            })
        : null);
  }

  Widget _ability(String id, String name, String info, int cost, int level) {
    final owned = Save.abilities.contains(id);
    final locked = Save.level < level;
    return _row(name, info, owned ? '✅ مفتوحة' : (locked ? '🔒 مستوى $level' : '💎 $cost'),
        !owned && !locked && Save.gems >= cost
            ? () => _buy(() {
                  Save.gems -= cost;
                  Save.abilities.add(id);
                })
            : null);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('التطوير  •  🪙 ${Save.coins}  •  💎 ${Save.gems}  •  ⭐ ${Save.level}')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListView(padding: const EdgeInsets.all(12), children: [
                _upgrade('⚔ السيف', 'ضرر أعلى بالسيف', Save.sword, () => Save.sword++),
                _upgrade('🛡 الدرع', 'صحة أكبر وضرر مستلم أقل', Save.armor, () => Save.armor++),
                _upgrade('🏹 القوس', 'سهام أقوى', Save.bow, () => Save.bow++),
                _ability('jump', 'القفزة المزدوجة', 'اقفز مرة ثانية في الهواء', 4, 2),
                _ability('spin', 'الإعصار الفولاذي', 'يضيف دوراناً قاتلاً إلى ضربة الطاقة', 8, 3),
                _ability('arrows', 'الرمية الثلاثية', 'ثلاثة سهام دفعة واحدة', 12, 4),
              ]),
            ),
          ),
        ),
      );
}

class Play extends StatefulWidget {
  final int index;
  const Play(this.index, {super.key});
  @override
  State<Play> createState() => _PlayState();
}

class _PlayState extends State<Play> with SingleTickerProviderStateMixin {
  late final Game g = Game(widget.index);
  late final Scenery scene = Scenery(widget.index, g.ledges);
  late final Ticker ticker;
  late final AppLifecycleListener life;
  Duration last = Duration.zero;
  int? movePointer;
  Offset knob = Offset.zero;
  bool stickUp = false, stickDown = false;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((now) {
      final dt = min((now - last).inMicroseconds / 1e6, 1 / 30);
      last = now;
      g.update(dt);
    })..start();
    life = AppLifecycleListener(onInactive: () => _pause(true));
  }

  @override
  void dispose() {
    ticker.dispose();
    life.dispose();
    scene.dispose();
    g.dispose();
    Save.store();
    super.dispose();
  }

  void _pause(bool v) {
    if (g.over) return;
    g.paused = v;
    g.move = 0;
    g.setBlock(false);
    movePointer = null;
    knob = Offset.zero;
    stickUp = stickDown = false;
    setState(() {});
  }

  void _goto(int i) => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Play(i)));

  Widget _key(Widget icon, VoidCallback down, {VoidCallback? up, double size = 62, bool off = false, Color color = const Color(0xff3aa8ff)}) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => down(),
        onPointerUp: (_) => up?.call(),
        onPointerCancel: (_) => up?.call(),
        child: Opacity(
          opacity: off ? .45 : 1,
          child: Container(
            width: size,
            height: size,
            margin: const EdgeInsets.all(4),
            padding: EdgeInsets.all(size * .18),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(colors: [Color(0xcc17323e), Color(0xdd060e14)]),
              border: Border.all(color: color, width: 3),
              boxShadow: [BoxShadow(color: color.withValues(alpha: .5), blurRadius: 10)],
            ),
            child: FittedBox(child: icon),
          ),
        ),
      );

  /// عصا التحكم: يمين/يسار للحركة، أعلى للقفز، أسفل للدفاع
  Widget _stick() {
    void aim(Offset p) {
      var d = p - const Offset(70, 70);
      if (d.distance > 45) d = d / d.distance * 45;
      knob = d;
      g.move = d.dx.abs() < 12 ? 0 : (d.dx > 0 ? 1 : -1);
      final up = d.dy < -30, down = d.dy > 30;
      if (up && !stickUp) g.jump();
      if (down != stickDown) g.setBlock(down);
      stickUp = up;
      stickDown = down;
    }

    void end(PointerEvent e) {
      if (e.pointer != movePointer) return;
      movePointer = null;
      g.move = 0;
      knob = Offset.zero;
      if (stickDown) g.setBlock(false);
      stickUp = stickDown = false;
    }

    const arrow = Color(0xaaffffff);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        movePointer = e.pointer;
        aim(e.localPosition);
      },
      onPointerMove: (e) {
        if (e.pointer == movePointer) aim(e.localPosition);
      },
      onPointerUp: end,
      onPointerCancel: end,
      child: Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x55101820), border: Border.all(color: Colors.white38, width: 3)),
        child: Stack(alignment: Alignment.center, children: [
          const Align(alignment: Alignment.topCenter, child: Icon(Icons.arrow_drop_up, color: arrow, size: 30)),
          const Align(alignment: Alignment.bottomCenter, child: Icon(Icons.arrow_drop_down, color: arrow, size: 30)),
          const Align(alignment: Alignment.centerLeft, child: Icon(Icons.arrow_left, color: arrow, size: 30)),
          const Align(alignment: Alignment.centerRight, child: Icon(Icons.arrow_right, color: arrow, size: 30)),
          Transform.translate(
            offset: knob,
            child: Container(width: 56, height: 56, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xbb7c8a90), border: Border.all(color: Colors.white60, width: 2))),
          ),
        ]),
      ),
    );
  }

  Widget _bar(double v, Color color, double width, [String label = '']) => Container(
        width: width,
        height: 18,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: const Color(0xee0a0f14), borderRadius: BorderRadius.circular(5), border: Border.all(color: Colors.black, width: 1.5)),
        child: Stack(fit: StackFit.expand, children: [
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: v.clamp(0.0, 1.0),
            child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          ),
          Center(child: Text(label, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 10, height: 1, fontWeight: FontWeight.w900))),
        ]),
      );

  Widget _pill(String icon, int value) => Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xdd0a1016), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white24)),
        child: Text('$icon  $value', style: const TextStyle(fontWeight: FontWeight.w900)),
      );

  Widget _hud() {
    final boss = g.bossFoe;
    final h = g.hero;
    return Stack(children: [
      Positioned.fill(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [
            Positioned(
              top: 6,
              left: 8,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Column(children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xff5b6d75), width: 3)),
                    child: CustomPaint(painter: PortraitPainter()),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
                    child: Text('Lv.${Save.level}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ]),
                const SizedBox(width: 6),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 7),
                  Row(children: [
                    const Icon(Icons.favorite, color: Color(0xffe8323c), size: 21),
                    _bar(h.hp / h.maxHp, const Color(0xffc8202c), 160, '${h.hp.ceil()} / ${h.maxHp.round()}'),
                  ]),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.bolt, color: Color(0xff3ab4ff), size: 21),
                    _bar(h.energy / Knight.maxEnergy, const Color(0xff1478d8), 150, '${h.energy.floor()} / ${Knight.maxEnergy.round()}'),
                  ]),
                ]),
              ]),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Row(children: [
                _pill('🪙', Save.coins),
                _pill('💎', Save.gems),
                _key(const Icon(Icons.pause), () => _pause(true), size: 46, color: Colors.white38),
              ]),
            ),
            Positioned(left: 14, bottom: 10, child: _stick()),
            Positioned(
              right: 8,
              bottom: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Row(children: [
                  _key(const Text('🏹'), g.fire, size: 50, off: h.bowCool > 0),
                  _key(const Icon(Icons.keyboard_double_arrow_up), g.jump, size: 56),
                  _key(const Icon(Icons.directions_run, color: Color(0xff8fdcff)), g.dodge, size: 64, off: h.rollCool > 0),
                ]),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  _key(CustomPaint(size: const Size(100, 100), painter: IconArt(1)), g.special, off: h.energy < 30),
                  _key(const Icon(Icons.shield, color: Colors.white), () => g.setBlock(true), up: () => g.setBlock(false), color: Colors.white54),
                  _key(CustomPaint(size: const Size(100, 100), painter: IconArt(0)), g.attack, size: 90),
                ]),
              ]),
            ),
          ]),
        ),
      ),
      Positioned(
        top: 52,
        left: 0,
        right: 0,
        child: IgnorePointer(
          child: Column(children: [
            Text(boss != null ? 'الزعيم العملاق' : '${g.stage.name}  •  👹 ${g.remaining}', style: const TextStyle(fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 6)])),
            if (boss != null) _bar(boss.hp / boss.maxHp, const Color(0xffd8242c), 240),
            if (g.remaining == 0 && !g.over) const Text('البوابة مفتوحة! توجّه يميناً ▶', style: TextStyle(color: teal)),
          ]),
        ),
      ),
      if (g.paused || (g.over && g.endT > 1))
        Positioned.fill(
          child: Container(
            color: Colors.black54,
            alignment: Alignment.center,
            child: SingleChildScrollView(
              child: Column(children: [
                Text(g.paused ? 'إيقاف مؤقت' : (g.won ? (g.index == stages.length - 1 ? '🏆 هزمت الزعيم وأنهيت اللعبة!' : '✨ اكتملت المرحلة') : '💀 سقط المحارب'),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: teal)),
                if (g.over) Text('غنيمتك: 🪙 ${g.earnedCoins}   XP ${g.earnedXp}'),
                const SizedBox(height: 10),
                if (g.paused) btn('متابعة', () => _pause(false)),
                if (g.won && g.index < stages.length - 1) btn('المرحلة التالية', () => _goto(g.index + 1)),
                btn('إعادة المرحلة', () => _goto(g.index)),
                btn('القائمة الرئيسية', () => Navigator.pop(context)),
              ]),
            ),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: g.paused || g.over,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _pause(true);
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: GamePainter(g, scene)))),
            Positioned.fill(child: SafeArea(child: ListenableBuilder(listenable: g, builder: (_, __) => _hud()))),
          ]),
        ),
      );
}
