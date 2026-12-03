import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/ai_service.dart';
import '../services/library.dart';
import '../services/sound_service.dart';
import '../widgets/open_book.dart';
import 'call_flow.dart';
import 'theme/colors.dart';
import 'theme/typography.dart';

class NightCallApp extends StatefulWidget {
  const NightCallApp({
    super.key,
    required this.aiService,
    required this.library,
    this.soundPlayer,
  });

  final AiService aiService;
  final Library library;
  final SoundPlayer? soundPlayer;

  @override
  State<NightCallApp> createState() => _NightCallAppState();
}

class _NightCallAppState extends State<NightCallApp> {
  late final SoundController _sound = SoundController(
    widget.soundPlayer ?? AssetSoundPlayer(),
  );

  @override
  void dispose() {
    _sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '하루를 수놓아 완성하는 두 권의 책',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: NCFonts.ui,
        colorScheme: ColorScheme.fromSeed(
          seedColor: NCColors.cherryBurgundy,
          primary: NCColors.cherryBurgundy,
        ),
        scaffoldBackgroundColor: NCColors.backdrop,
      ),
      // 책 화면과 대화 상자도 같은 휴대전화 틀 안에서 열린다.
      builder: (context, child) => ColoredBox(
        color: NCColors.backdrop,
        child: _DeviceFrame(child: child!),
      ),
      home: CallFlow(
        aiService: widget.aiService,
        sound: _sound,
        library: widget.library,
      ),
    );
  }
}

/// 좁은 화면은 꽉 채우고, 넓은 화면(웹)은 휴대전화 크기로 가운데에 놓는다.
/// 책을 펼친 동안([WideFrame])에는 두 쪽이 보이도록 넓힌다.
class _DeviceFrame extends StatelessWidget {
  const _DeviceFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final framed = screen.width > 480;
    final radius = BorderRadius.circular(framed ? 26 : 0);

    return ValueListenableBuilder<int>(
      valueListenable: WideFrame.requests,
      builder: (context, wide, _) {
        final width = !framed
            ? screen.width
            : wide > 0
            ? math.max(430.0, math.min(1180.0, screen.width - 40))
            : 430.0;
        return Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            width: width,
            height: framed
                ? math.min(900, math.max(540, screen.height - 28))
                : screen.height,
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: framed
                  ? const [
                      BoxShadow(
                        color: Color(0x2426211E),
                        blurRadius: 90,
                        offset: Offset(0, 28),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(borderRadius: radius, child: child),
          ),
        );
      },
    );
  }
}
