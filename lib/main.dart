import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  ThemeData theme(Brightness b) => ThemeData(
      colorSchemeSeed: const Color(0xff2d5bff),
      brightness: b,
      fontFamily: GoogleFonts.readexPro().fontFamily,
      scaffoldBackgroundColor: b == Brightness.light ? const Color(0xfff4f5fa) : const Color(0xff141416));
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BY HIM',
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: prefs.getString('token') == null ? const Login() : const Shell(),
      );
}

void goTo(BuildContext c, Widget w) =>
    Navigator.of(c).pushReplacement(MaterialPageRoute(builder: (_) => w));

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _Login();
}

class _Login extends State<Login> {
  final phone = TextEditingController(), code = TextEditingController();
  bool busy = false;
  String? error;
  Future<void> submit() async {
    setState(() { busy = true; error = null; });
    try {
      await login(phone.text, code.text);
      if (mounted) goTo(context, const Shell());
    } catch (e) {
      if (mounted) setState(() { busy = false; error = e is String ? e : 'اتأكد من النت وجرّب تاني'; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
            const Text('BY HIM', textAlign: TextAlign.center, style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900)),
            const SizedBox(height: 32),
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الموبايل', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: code, decoration: InputDecoration(labelText: 'الكود', errorText: error, border: const OutlineInputBorder())),
            const SizedBox(height: 16),
            FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'جاري التحقق...' : 'دخول')),
          ]),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _Shell();
}

class _Shell extends State<Shell> {
  int tab = 0;
  List exams = cachedExams();
  String? note;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> logout() async {
    await prefs.clear();
    if (mounted) goTo(context, const Login());
  }

  Future<void> refresh() async {
    try {
      final list = await fetchExams();
      if (mounted) setState(() { exams = list; note = null; });
    } catch (e) {
      if (e == 'auth') return logout();
      if (mounted) setState(() => note = 'مفيش اتصال، دي آخر بيانات محفوظة');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(const ['الامتحانات', 'الشات', 'JIN', 'حسابي'][tab], style: const TextStyle(fontWeight: FontWeight.w900))),
        // IndexedStack keeps both tabs alive, so switching never reloads
        body: IndexedStack(index: tab, children: [
          RefreshIndicator(
            onRefresh: refresh,
            child: ListView(padding: const EdgeInsets.all(12), children: [
              if (note != null) Text(note!, textAlign: TextAlign.center),
              if (exams.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Text('مفيش امتحانات ظاهرة', textAlign: TextAlign.center)),
              for (final e in exams) ExamCard(e),
            ]),
          ),
          soon('الشات'),
          soon('JIN'),
          Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(prefs.getString('name') ?? '', style: const TextStyle(fontSize: 22)),
            TextButton(onPressed: logout, child: const Text('تسجيل خروج')),
          ])),
        ]),
        bottomNavigationBar: Dock(tab, (i) => setState(() => tab = i)),
      );

  Widget soon(String t) => Center(child: Text('$t قريباً'));
}

class ExamCard extends StatelessWidget {
  const ExamCard(this.e, {super.key});
  final dynamic e;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? const Color(0xff161c3b) : Colors.white;
    final ink = dark ? const Color(0xffeef0ff) : const Color(0xff141a33);
    final muted = dark ? const Color(0xffa3acd1) : const Color(0xff68728f);
    const tone = Color(0xffff6a55);
    Widget glass(Widget child, double r, EdgeInsets pad) => Container(
        padding: pad,
        decoration: BoxDecoration(
            color: card.withValues(alpha: .55),
            borderRadius: BorderRadius.circular(r),
            border: Border.all(color: tone.withValues(alpha: .35))),
        child: child);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color.alphaBlend(tone.withValues(alpha: .09), card), card]),
          boxShadow: const [BoxShadow(color: Color(0x220e1d4a), blurRadius: 24, offset: Offset(0, 10))]),
      child: CustomPaint(
        painter: Liquid(tone.withValues(alpha: .28)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              glass(const Text('متاح', style: TextStyle(color: tone, fontWeight: FontWeight.w900, fontSize: 12)), 20, const EdgeInsets.symmetric(horizontal: 12, vertical: 5)),
              glass(const Icon(Icons.play_arrow_rounded, color: tone, size: 22), 13, const EdgeInsets.all(7)),
            ]),
            const SizedBox(height: 22),
            glass(
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${e['title'] ?? 'امتحان'}', style: TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w900)),
                  if ('${e['desc'] ?? ''}'.isNotEmpty) Text('${e['desc']}', style: TextStyle(color: muted, fontSize: 13, height: 1.85)),
                  Text('${e['n'] ?? ''} سؤال', style: TextStyle(color: muted, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  Divider(color: tone.withValues(alpha: .35)),
                  const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('ابدأ الامتحان', style: TextStyle(color: tone, fontSize: 12, fontWeight: FontWeight.w900)),
                    Icon(Icons.arrow_forward, color: tone, size: 16),
                  ]),
                ]),
                20,
                const EdgeInsets.fromLTRB(12, 10, 12, 8)),
          ]),
        ),
      ),
    );
  }
}

class Liquid extends CustomPainter {
  Liquid(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final y = s.height * .62, w = s.width;
    c.drawPath(
        Path()
          ..moveTo(0, y)
          ..cubicTo(w * .25, y - 24, w * .45, y + 24, w * .7, y)
          ..quadraticBezierTo(w * .87, y - 16, w, y)
          ..lineTo(w, s.height)
          ..lineTo(0, s.height)
          ..close(),
        Paint()..color = color);
  }

  @override
  bool shouldRepaint(Liquid old) => old.color != color;
}

class Dock extends StatelessWidget {
  const Dock(this.tab, this.onTap, {super.key});
  final int tab;
  final ValueChanged<int> onTap;
  static const items = [
    (Icons.assignment_outlined, 'الامتحانات'),
    (Icons.chat_bubble_outline, 'الشات'),
    (Icons.auto_awesome, 'JIN'),
    (Icons.person_outline, 'حسابي'),
  ];
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 20)]),
        child: Row(children: [
          for (final (i, it) in items.indexed)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(color: tab == i ? const Color(0xff2d5bff) : Colors.transparent, borderRadius: BorderRadius.circular(24)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(it.$1, size: 22, color: tab == i ? Colors.white : scheme.onSurfaceVariant),
                    Text(it.$2, style: TextStyle(fontSize: 10, color: tab == i ? Colors.white : scheme.onSurfaceVariant)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
