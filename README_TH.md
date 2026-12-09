# MoneyFlow Android – Starter Project

โปรเจกต์เริ่มต้น Flutter สำหรับแอปบัญชีรายรับรายจ่ายส่วนตัว

## มีอะไรในชุดนี้
- สมัคร/เข้าสู่ระบบด้วยอีเมลและรหัสผ่านผ่าน Firebase Authentication
- ปุ่ม Google และ Facebook (ต้องตั้งค่า provider และ Android app ก่อน)
- แสดงยอดรายรับ รายจ่าย และยอดคงเหลือ
- เพิ่มรายการและลบรายการ
- เก็บรายการแยกตาม Firebase UID ใน Cloud Firestore
- กฎ Firestore จำกัดให้ผู้ใช้เข้าถึงข้อมูลของ UID ตัวเอง

## สิ่งที่ต้องมี
- Flutter SDK และ Android Studio
- โปรเจกต์ Firebase
- Android package name ที่ลงทะเบียนใน Firebase

## วิธีเริ่มต้น
1. ติดตั้ง Flutter และ Android Studio
2. สร้างโปรเจกต์ Firebase และเพิ่ม Android app โดยกำหนด package name เช่น `com.example.moneyflow`
3. เปิด Authentication ใน Firebase Console แล้วเปิด Email/Password, Google และ Facebook ตามที่ต้องการ
4. ติดตั้ง FlutterFire CLI และรัน `flutterfire configure` ในโฟลเดอร์โปรเจกต์
5. ใน `lib/main.dart` เพิ่ม `import 'firebase_options.dart';` แล้วเปลี่ยน `Firebase.initializeApp()` เป็น `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
6. เปิด Cloud Firestore และนำ `firestore.rules` ไปตั้งในแท็บ Rules
7. ตั้งค่า SHA-1/SHA-256 สำหรับ Google sign-in และตั้งค่า Facebook App ID, Client Token และ Android key hash ตามคู่มือผู้ให้บริการ
8. รัน `flutter pub get`
9. รัน `flutter run` เพื่อทดสอบบน Android

## สร้าง APK
หลังตั้งค่า Firebase และทดสอบแล้ว:
`flutter build apk --release`

ไฟล์ APK จะอยู่ที่ `build/app/outputs/flutter-apk/app-release.apk`

## ข้อควรทราบ
- ชุดนี้เป็น source starter ไม่ใช่ APK ที่ build แล้ว
- Google/Facebook sign-in จะทำงานหลังตั้งค่าคอนโซลและไฟล์ Android ตามคู่มือทางการ
- ยังไม่มีระบบลืมรหัสผ่าน, export Excel, กราฟ, งบประมาณ หรือ AI ในชุดเริ่มต้นนี้
- ห้ามเผยแพร่ Firestore ด้วยกฎเปิดอ่าน/เขียนสาธารณะ
- ควรเพิ่มการตรวจสอบข้อมูล, การทดสอบ และนโยบายความเป็นส่วนตัวก่อนเผยแพร่จริง
