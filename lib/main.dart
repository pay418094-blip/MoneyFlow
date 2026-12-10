import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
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

  Future<void> facebookLogin() async {
    setState(() { busy = true; error = null; });
    try {
      final result = await FacebookAuth.instance.login();
      if (result.status != LoginStatus.success || result.accessToken == null) {
        setState(() => error = 'เข้าสู่ระบบ Facebook ไม่สำเร็จหรือถูกยกเลิก');
        return;
      }
      final credential = FacebookAuthProvider.credential(
        result.accessToken!.tokenString,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? 'Facebook login ไม่สำเร็จ');
    } catch (_) {
      setState(() => error = 'Facebook login ยังไม่ได้ตั้งค่าใน Firebase');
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
                  OutlinedButton.icon(onPressed: busy ? null : facebookLogin,
                    icon: const Icon(Icons.facebook), label: const Text('ดำเนินการต่อด้วย Facebook')),
                  TextButton(onPressed: () => setState(() { register = !register; error = null; }),
                    child: Text(register ? 'มีบัญชีแล้ว? เข้าสู่ระบบ' : 'ยังไม่มีบัญชี? สมัครสมาชิก')),
                  if (busy) const Center(child: Padding(
                    padding: EdgeInsets.all(8), child: CircularProgressIndicator())),
                  if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 12),
                  const Text('ต้องตั้งค่า Firebase และผู้ให้บริการล็อกอินก่อนใช้งานจริง',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final money = NumberFormat.currency(locale: 'th_TH', symbol: '฿', decimalDigits: 2);
  String get uid => FirebaseAuth.instance.currentUser!.uid;
  CollectionReference<Map<String, dynamic>> get records =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('transactions');

  Future<void> addRecord() async {
    final amount = TextEditingController();
    final note = TextEditingController();
    String type = 'expense';
    String category = 'อาหาร';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: const Text('เพิ่มรายการ'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: type, decoration: const InputDecoration(labelText: 'ประเภท'),
            items: const [
              DropdownMenuItem(value: 'income', child: Text('รายรับ')),
              DropdownMenuItem(value: 'expense', child: Text('รายจ่าย')),
            ], onChanged: (v) => refresh(() => type = v ?? 'expense')),
          DropdownButtonFormField<String>(
            value: category, decoration: const InputDecoration(labelText: 'หมวดหมู่'),
            items: const ['อาหาร','เดินทาง','ช้อปปิ้ง','บ้าน','เงินเดือน','ธุรกิจ','อื่นๆ']
              .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => refresh(() => category = v ?? 'อื่นๆ')),
          TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'จำนวนเงิน (บาท)')),
          TextField(controller: note, decoration: const InputDecoration(labelText: 'รายละเอียด')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('บันทึก')),
        ],
      )),
    );
    final value = double.tryParse(amount.text.trim().replaceAll(',', ''));
    final noteText = note.text.trim();
    amount.dispose(); note.dispose();
    if (ok != true) return;
    if (value == null || value <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('กรุณากรอกจำนวนเงินให้ถูกต้อง')));
      }
      return;
    }
    await records.add({
      'type': type, 'category': category, 'amount': value,
      'note': noteText, 'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MoneyFlow'),
        actions: [IconButton(tooltip: 'ออกจากระบบ',
          onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout))]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addRecord, icon: const Icon(Icons.add), label: const Text('เพิ่มรายการ')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: records.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('โหลดข้อมูลไม่สำเร็จ'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          double income = 0, expense = 0;
          for (final d in docs) {
            final data = d.data();
            final value = (data['amount'] as num?)?.toDouble() ?? 0;
            if (data['type'] == 'income') income += value; else expense += value;
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
            Card(color: const Color(0xFF173A36), child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('ยอดคงเหลือ', style: TextStyle(color: Colors.white70)),
                Text(money.format(income - expense),
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Text('รายรับ  ${money.format(income)}', style: const TextStyle(color: Colors.greenAccent)),
                Text('รายจ่าย  ${money.format(expense)}', style: const TextStyle(color: Colors.orangeAccent)),
              ]),
            )),
            const SizedBox(height: 18),
            const Text('ประวัติรายการ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (docs.isEmpty) const Padding(
              padding: EdgeInsets.all(28), child: Text('ยังไม่มีรายการ กด “เพิ่มรายการ” เพื่อเริ่มบันทึก')),
            ...docs.map((doc) {
              final d = doc.data();
              final isIncome = d['type'] == 'income';
              final value = (d['amount'] as num?)?.toDouble() ?? 0;
              return Card(child: ListTile(
                leading: CircleAvatar(child: Icon(isIncome ? Icons.arrow_downward : Icons.arrow_upward)),
                title: Text((d['note'] as String?)?.isNotEmpty == true ? d['note'] : (d['category'] ?? 'รายการ').toString()),
                subtitle: Text('${d['category'] ?? ''} · ${isIncome ? 'รายรับ' : 'รายจ่าย'}'),
                trailing: Text('${isIncome ? '+' : '-'}${money.format(value)}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: isIncome ? Colors.green : Colors.red)),
                onLongPress: () async {
                  final delete = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
                    title: const Text('ลบรายการนี้?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('ลบ')),
                    ]));
                  if (delete == true) await doc.reference.delete();
                },
              ));
            }),
            const Padding(padding: EdgeInsets.only(top: 12),
              child: Text('เคล็ดลับ: กดค้างที่รายการเพื่อลบ', style: TextStyle(color: Colors.black54, fontSize: 12))),
          ]);
        },
      ),
    );
  }
}
