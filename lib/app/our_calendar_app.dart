
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:our_calendar/app/app_controller.dart';
import 'package:our_calendar/app/home_page.dart';
import 'package:our_calendar/app/login_page.dart';

class OurCalendarApp extends StatelessWidget {
  const OurCalendarApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6E4B8B);

    return MaterialApp(
      title: '우리의 달력',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
          surface: const Color(0xFFFFFBFF),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF8FC),
        useMaterial3: true,
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(16),
            ),
          ),
        ),
      ),

      // Firebase 로그인 상태 확인
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {

          // 로그인 상태 확인 중
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          // 인증 상태 확인 오류
          if (snapshot.hasError) {
            return const Scaffold(
              body: Center(
                child: Text('인증 상태를 확인하지 못했습니다.'),
              ),
            );
          }

          // 로그인되지 않은 상태
          if (snapshot.data == null) {
            return const LoginPage();
          }

          // 로그인된 상태
          return _SignedInHome(
            key: ValueKey(snapshot.data!.uid),
          );
        },
      ),
    );
  }
}

// 로그인 사용자 전용 달력
class _SignedInHome extends StatefulWidget {
  const _SignedInHome({super.key});

  @override
  State<_SignedInHome> createState() =>
      _SignedInHomeState();
}

class _SignedInHomeState extends State<_SignedInHome> {
  late final AppController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HomePage(controller: _controller);
  }
}
