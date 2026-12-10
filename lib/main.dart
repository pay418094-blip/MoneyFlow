import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';

// Before running: configure Firebase for Android with FlutterFire CLI,
// then uncomment the firebase_options import and initializeApp options below.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MoneyFlowApp());
}

class MoneyFlowApp extends StatelessWidget {
  const MoneyFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MoneyFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF16866B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F8F7),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snapshot.data == null ? const LoginPage() : const HomePage();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false;
  bool busy = false;
  String? error;

  Future<void> runEmailAuth() async {
    setState(() { busy = true; error = null; });
    try {
      if (register) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.text.trim(), password: password.text,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text.trim(), password: password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? 'เข้าสู่ระบบไม่สำเร็จ');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> googleLogin() async {
    setState(() { busy = true; error = null; });
    try {
      final account = await GoogleSignIn().signIn();
      if (account == null) return;
      final tokens = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: tokens.accessToken, idToken: tokens.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? 'Google login ไม่สำเร็จ');
    } catch (_) {
      setState(() => error = 'Google login ยังไม่ได้ตั้งค่าใน Firebase');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.account_balance_wallet_rounded, size: 58, color: Color(0xFF16866B)),
                  const SizedBox(height: 10),
                  const Text('MoneyFlow', textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                  const Text('จัดการเงินของคุณในที่เดียว', textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  Text(register ? 'สร้างบัญชี' : 'เข้าสู่ระบบ',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(controller: email, keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'อีเมล', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: password, obscureText: true,
                    decoration: const InputDecoration(labelText: 'รหัสผ่าน (อย่างน้อย 6 ตัว)', border: OutlineInputBorder())),
                  const SizedBox(height: 14),
                  FilledButton(onPressed: busy ? null : runEmailAuth,
                    child: Text(register ? 'สมัครสมาชิกด้วยอีเมล' : 'เข้าสู่ระบบด้วยอีเมล')),
                  OutlinedButton.icon(onPressed: busy ? null : googleLogin,
                    icon: const Icon(Icons.g_mobiledata), label: const Text('ดำเนินการต่อด้วย Google')),
                  TextButton(onPressed: () => setState(() { register = !register; error = null; }),
                    child: Text(register ? 'มีบัญชีแล้ว? เข้าสู่ระบบ' : 'ยังไม่มีบัญชี? สมัครสมาชิก')),
                  if (busy) const Center(child: Padding(
                    padding: EdgeInsets.all(8), child: CircularProgressIndicator())),
                  if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const kExpenseCategories = ['อาหาร', 'เดินทาง', 'ช้อปปิ้ง', 'บ้าน', 'สุขภาพ', 'บันเทิง', 'อื่นๆ'];
const kIncomeCategories = ['เงินเดือน', 'ธุรกิจ', 'อื่นๆ'];
const kMonths = [
  'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
  'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม',
];
const kMonthsShort = [
  'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
  'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
];
const kChartColors = [
  Color(0xFF16866B), Color(0xFFF59E0B), Color(0xFF3B82F6), Color(0xFFEF4444),
  Color(0xFF8B5CF6), Color(0xFFEC4899), Color(0xFF6B7280),
];

String fmtDate(DateTime d) => '${d.day} ${kMonthsShort[d.month - 1]} ${d.year + 543}';
String fmtNum(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

class Tx {
  Tx(this.ref, this.type, this.category, this.amount, this.note, this.date);
  final DocumentReference<Map<String, dynamic>> ref;
  final String type;
  final String category;
  final double amount;
  final String note;
  final DateTime date;
  bool get isIncome => type == 'income';

  factory Tx.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final ts = (d['date'] ?? d['createdAt']) as Timestamp?;
    return Tx(
      doc.reference,
      (d['type'] ?? 'expense').toString(),
      (d['category'] ?? 'อื่นๆ').toString(),
      (d['amount'] as num?)?.toDouble() ?? 0,
      (d['note'] ?? '').toString(),
      ts?.toDate() ?? DateTime.now(),
    );
  }
}

class RecordDialog extends StatefulWidget {
  const RecordDialog({super.key, this.existing, required this.defaultDate});
  final Tx? existing;
  final DateTime defaultDate;
  @override
  State<RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<RecordDialog> {
  late final TextEditingController amount;
  late final TextEditingController note;
  late String type;
  late String category;
  late DateTime date;
  String? error;

  List<String> get categories => type == 'income' ? kIncomeCategories : kExpenseCategories;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    amount = TextEditingController(text: e == null ? '' : fmtNum(e.amount));
    note = TextEditingController(text: e?.note ?? '');
    type = e?.type ?? 'expense';
    category = e?.category ?? kExpenseCategories.first;
    if (!categories.contains(category)) category = 'อื่นๆ';
    date = e?.date ?? widget.defaultDate;
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final first = DateTime(2020);
    final picked = await showDatePicker(
      context: context,
      initialDate: date.isBefore(first) ? first : date,
      firstDate: first,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => date = picked);
  }

  void save() {
    final v = double.tryParse(amount.text.trim().replaceAll(',', ''));
    if (v == null || v <= 0) {
      setState(() => error = 'กรุณากรอกจำนวนเงินให้ถูกต้อง');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'type': type,
      'category': category,
      'amount': v,
      'note': note.text.trim(),
      'date': date,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'เพิ่มรายการ' : 'แก้ไขรายการ'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment<String>(value: 'expense', label: Text('รายจ่าย')),
              ButtonSegment<String>(value: 'income', label: Text('รายรับ')),
            ],
            selected: {type},
            onSelectionChanged: (s) => setState(() {
              type = s.first;
              if (!categories.contains(category)) category = categories.first;
            }),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey(type),
            value: category,
            decoration: const InputDecoration(labelText: 'หมวดหมู่'),
            items: categories
                .map((v) => DropdownMenuItem<String>(value: v, child: Text(v)))
                .toList(),
            onChanged: (v) => setState(() => category = v ?? 'อื่นๆ'),
          ),
          TextField(
            controller: amount,
            autofocus: widget.existing == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'จำนวนเงิน (บาท)'),
          ),
          TextField(
            controller: note,
            decoration: const InputDecoration(labelText: 'รายละเอียด'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: pickDate,
            icon: const Icon(Icons.calendar_today, size: 18),
            label: Text(fmtDate(date)),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')),
        FilledButton(onPressed: save, child: const Text('บันทึก')),
      ],
    );
  }
}

class LimitDialog extends StatefulWidget {
  const LimitDialog({super.key, required this.category, this.current});
  final String category;
  final double? current;
  @override
  State<LimitDialog> createState() => _LimitDialogState();
}

class _LimitDialogState extends State<LimitDialog> {
  late final TextEditingController ctrl;
  String? error;

  @override
  void initState() {
    super.initState();
    final c = widget.current;
    ctrl = TextEditingController(text: c == null ? '' : fmtNum(c));
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void save() {
    final v = double.tryParse(ctrl.text.trim().replaceAll(',', ''));
    if (v == null || v <= 0) {
      setState(() => error = 'กรุณากรอกจำนวนเงินให้ถูกต้อง');
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('งบหมวด ${widget.category}'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: 'งบต่อเดือน (บาท)', errorText: error),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')),
        if (widget.current != null)
          TextButton(onPressed: () => Navigator.pop(context, 0.0), child: const Text('ลบงบ')),
        FilledButton(onPressed: save, child: const Text('บันทึก')),
      ],
    );
  }
}

class DonutPainter extends CustomPainter {
  DonutPainter(this.values, this.colors);
  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    final stroke = size.width * 0.18;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    double start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = colors[i % colors.length];
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(DonutPainter oldDelegate) => true;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final money = NumberFormat.currency(locale: 'th_TH', symbol: '฿', decimalDigits: 2);
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  int tab = 0;

  String get uid => FirebaseAuth.instance.currentUser!.uid;
  DocumentReference<Map<String, dynamic>> get userDoc =>
      FirebaseFirestore.instance.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> get records => userDoc.collection('transactions');

  Future<void> openRecord([Tx? existing]) async {
    final now = DateTime.now();
    final defaultDate = (now.year == month.year && now.month == month.month)
        ? now
        : DateTime(month.year, month.month, 1);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => RecordDialog(existing: existing, defaultDate: defaultDate),
    );
    if (result == null) return;
    final data = <String, dynamic>{
      'type': result['type'],
      'category': result['category'],
      'amount': result['amount'],
      'note': result['note'],
      'date': Timestamp.fromDate(result['date'] as DateTime),
    };
    if (existing == null) {
      await records.add({...data, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await existing.ref.update(data);
    }
  }

  Future<void> deleteRecord(Tx t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ลบรายการนี้?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('ลบ')),
        ],
      ),
    );
    if (ok == true) await t.ref.delete();
  }

  Future<void> setLimit(String cat, Map<String, double> budgets) async {
    final v = await showDialog<double>(
      context: context,
      builder: (_) => LimitDialog(category: cat, current: budgets[cat]),
    );
    if (v == null) return;
    final next = Map<String, double>.from(budgets);
    if (v <= 0) {
      next.remove(cat);
    } else {
      next[cat] = v;
    }
    await userDoc.set({'budgets': next}, SetOptions(mergeFields: ['budgets']));
  }

  Widget monthBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: () => setState(() => month = DateTime(month.year, month.month - 1)),
            icon: const Icon(Icons.chevron_left),
          ),
          SizedBox(
            width: 170,
            child: Text(
              '${kMonths[month.month - 1]} ${month.year + 543}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => month = DateTime(month.year, month.month + 1)),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget sectionCard(String title, Widget child) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget barRow(String label, double value, double maxV, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text(money.format(value), style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: maxV <= 0 ? 0.0 : value / maxV,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: color,
            backgroundColor: Colors.black12,
          ),
        ],
      ),
    );
  }

  Widget listTab(List<Tx> items) {
    double income = 0, expense = 0;
    for (final t in items) {
      if (t.isIncome) {
        income += t.amount;
      } else {
        expense += t.amount;
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      children: [
        Card(
          color: const Color(0xFF173A36),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ยอดคงเหลือเดือนนี้', style: TextStyle(color: Colors.white70)),
                Text(
                  money.format(income - expense),
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text('รายรับ  ${money.format(income)}', style: const TextStyle(color: Colors.greenAccent)),
                Text('รายจ่าย  ${money.format(expense)}', style: const TextStyle(color: Colors.orangeAccent)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text('ประวัติรายการ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Text('เดือนนี้ยังไม่มีรายการ กด “เพิ่มรายการ” เพื่อเริ่มบันทึก'),
          ),
        ...items.map(
          (t) => Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(t.isIncome ? Icons.arrow_downward : Icons.arrow_upward),
              ),
                            title: Text(t.note.isNotEmpty ? t.note : t.category),
              subtitle: Text('${t.category} · ${fmtDate(t.date)}'),
              trailing: Text(
                '${t.isIncome ? '+' : '-'}${money.format(t.amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: t.isIncome ? Colors.green : Colors.red,
                ),
              ),
              onTap: () => openRecord(t),
              onLongPress: () => deleteRecord(t),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text(
            'เคล็ดลับ: แตะที่รายการเพื่อแก้ไข กดค้างเพื่อลบ',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget categoryChart(List<MapEntry<String, double>> cats) {
    final total = cats.fold<double>(0, (a, e) => a + e.value);
    if (total <= 0) {
      return const Text('ยังไม่มีรายจ่ายในเดือนนี้', style: TextStyle(color: Colors.black54));
    }
    final values = cats.map((e) => e.value).toList();
    final colors = [for (var i = 0; i < cats.length; i++) kChartColors[i % kChartColors.length]];
    return Column(
      children: [
        SizedBox(
          width: 180,
          height: 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(size: const Size(180, 180), painter: DonutPainter(values, colors)),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('รายจ่ายรวม', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  Text(money.format(total), style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < cats.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: colors[i], shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(cats[i].key)),
                Text('${(cats[i].value / total * 100).toStringAsFixed(0)}%  ${money.format(cats[i].value)}'),
              ],
            ),
          ),
      ],
    );
  }

  Widget trendChart(List<Tx> all) {
    final months = [for (var i = 0; i < 6; i++) DateTime(month.year, month.month - 5 + i)];
    final inc = <double>[];
    final exp = <double>[];
    for (final m in months) {
      double a = 0, b = 0;
      for (final t in all) {
        if (t.date.year == m.year && t.date.month == m.month) {
          if (t.isIncome) {
            a += t.amount;
          } else {
            b += t.amount;
          }
        }
      }
      inc.add(a);
      exp.add(b);
    }
    double maxV = 0;
    for (final v in [...inc, ...exp]) {
      if (v > maxV) maxV = v;
    }
    double h(double v) => maxV <= 0 ? 2.0 : math.max(2.0, v / maxV * 110);
    Widget bar(double v, Color c) => Container(
          width: 10,
          height: h(v),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
        );
    Widget dot(Color c, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        );
    return Column(
      children: [
        SizedBox(
          height: 130,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 6; i++)
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      bar(inc[i], Colors.green),
                      const SizedBox(width: 3),
                      bar(exp[i], Colors.orange),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < 6; i++)
              Expanded(
                child: Text(
                  kMonthsShort[months[i].month - 1],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            dot(Colors.green, 'รายรับ'),
            const SizedBox(width: 16),
            dot(Colors.orange, 'รายจ่าย'),
          ],
        ),
      ],
    );
  }
  Widget summaryTab(List<Tx> all, List<Tx> items) {
    double income = 0, expense = 0;
    final byCat = <String, double>{};
    for (final t in items) {
      if (t.isIncome) {
        income += t.amount;
      } else {
        expense += t.amount;
        byCat[t.category] = (byCat[t.category] ?? 0) + t.amount;
      }
    }
    final cats = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxV = income > expense ? income : expense;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        sectionCard(
          'รายรับ เทียบ รายจ่าย',
          Column(
            children: [
              barRow('รายรับ', income, maxV, Colors.green),
              barRow('รายจ่าย', expense, maxV, Colors.orange),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'คงเหลือ ${money.format(income - expense)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: income >= expense ? Colors.green : Colors.red,
                  ),
                ),
              ),
            ],
          ),
        ),
        sectionCard('รายจ่ายตามหมวดหมู่', categoryChart(cats)),
        sectionCard('6 เดือนล่าสุด', trendChart(all)),
      ],
    );
  }

  Widget budgetTile(String cat, double spent, Map<String, double> budgets) {
    final limit = budgets[cat] ?? 0;
    final has = limit > 0;
    final ratio = has ? spent / limit : 0.0;
    final color = ratio >= 1 ? Colors.red : (ratio >= 0.8 ? Colors.orange : Colors.green);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setLimit(cat, budgets),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(cat, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    has
                        ? '${money.format(spent)} / ${money.format(limit)}'
                        : (spent > 0 ? money.format(spent) : 'แตะเพื่อตั้งงบ'),
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
              if (has) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: ratio > 1 ? 1.0 : ratio,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                  color: color,
                  backgroundColor: Colors.black12,
                ),
                const SizedBox(height: 4),
                Text(
                  spent > limit
                      ? 'เกินงบ ${money.format(spent - limit)}'
                      : 'เหลือ ${money.format(limit - spent)}',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
              if (!has && spent > 0)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'ยังไม่ได้ตั้งงบ แตะเพื่อตั้ง',
                    style: TextStyle(fontSize: 12, color: Colors.black45),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget budgetTab(List<Tx> items) {
    final spent = <String, double>{};
    for (final t in items) {
      if (!t.isIncome) spent[t.category] = (spent[t.category] ?? 0) + t.amount;
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userDoc.snapshots(),
      builder: (context, snap) {
        final budgets = <String, double>{};
        final raw = snap.data?.data()?['budgets'];
        if (raw is Map) {
          raw.forEach((k, v) {
            if (v is num) budgets[k.toString()] = v.toDouble();
          });
        }
        double totalLimit = 0, totalSpent = 0;
        for (final c in kExpenseCategories) {
          final l = budgets[c] ?? 0;
          if (l > 0) {
            totalLimit += l;
            totalSpent += spent[c] ?? 0;
          }
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            sectionCard(
              'งบรวมต่อเดือน',
              totalLimit <= 0
                  ? const Text('ยังไม่ได้ตั้งงบ แตะที่หมวดด้านล่างเพื่อตั้งงบ',
                      style: TextStyle(color: Colors.black54))
                  : Column(
                      children: [
                        barRow('ใช้ไปแล้ว', totalSpent, totalLimit, totalSpent > totalLimit ? Colors.red : Colors.green),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            totalSpent > totalLimit
                                ? 'เกินงบ ${money.format(totalSpent - totalLimit)}'
                                : 'เหลือ ${money.format(totalLimit - totalSpent)} จากงบ ${money.format(totalLimit)}',
                          ),
                        ),
                      ],
                    ),
            ),
            for (final c in kExpenseCategories) budgetTile(c, spent[c] ?? 0, budgets),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'งบที่ตั้งไว้ใช้กับทุกเดือน แตะที่หมวดเพื่อแก้ไขหรือลบ',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MoneyFlow'),
        actions: [
          IconButton(
            tooltip: 'ออกจากระบบ',
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: () => openRecord(),
              icon: const Icon(Icons.add),
              label: const Text('เพิ่มรายการ'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'รายการ'),
          NavigationDestination(icon: Icon(Icons.pie_chart), label: 'สรุป'),
          NavigationDestination(icon: Icon(Icons.savings), label: 'งบประมาณ'),
        ],
      ),
      body: Column(
        children: [
          monthBar(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: records.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('โหลดข้อมูลไม่สำเร็จ'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final all = snapshot.data!.docs.map(Tx.fromDoc).toList();
                final items = all
                    .where((t) => t.date.year == month.year && t.date.month == month.month)
                    .toList()
                  ..sort((a, b) => b.date.compareTo(a.date));
                if (tab == 1) return summaryTab(all, items);
                if (tab == 2) return budgetTab(items);
                return listTab(items);
              },
            ),
          ),
        ],
      ),
    );
  }
}