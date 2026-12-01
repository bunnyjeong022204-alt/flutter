import 'package:flutter/material.dart';

import '../features/design_system/design_system_screen.dart';
import 'theme/theme.dart';

class NightCallApp extends StatelessWidget {
  const NightCallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // 앱 전환기·브라우저 탭에만 쓰이는 이름. 화면 안에는 표시하지 않는다.
      title: '전화',
      debugShowCheckedModeBanner: false,
      theme: buildNightCallTheme(),
      // Phase 2에서 IntroScreen(전화기 수신 화면)으로 바뀐다.
      home: const DesignSystemScreen(),
    );
  }
}
