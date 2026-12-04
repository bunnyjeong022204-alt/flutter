import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/ai_service.dart';
import '../services/library.dart';
import '../services/sound_service.dart';
import '../services/voice_service.dart';
import 'call_flow.dart';
import 'look_scope.dart';
import 'theme/colors.dart';
import 'theme/typography.dart';

class NightCallApp extends StatefulWidget {
  const NightCallApp({
    super.key,
    required this.aiService,
    required this.library,
    this.soundPlayer,
    this.voice,
  });

  final AiService aiService;
  final Library library;
  final SoundPlayer? soundPlayer;

  /// 받아쓰기·읽어 주기. 비우면 플랫폼 기본(웹이면 브라우저 기능).
  final VoiceService? voice;

  @override
  State<NightCallApp> createState() => _NightCallAppState();
}

class _NightCallAppState extends State<NightCallApp> {
  late final SoundController _sound = SoundController(
    widget.soundPlayer ?? AssetSoundPlayer(),
    // 설정에서 고른 값을 이 브라우저에서 읽는다.
    widget.library.soundEnabled,
  );
  late final VoiceService _voice = widget.voice ?? VoiceService.platform();

  @override
  void dispose() {
    _sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '일필로',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: NCFonts.chat,
        // 기본 UI 부품 색도 디자인 시스템의 역할 토큰에 맞춘다(docs/DESIGN_SYSTEM.md §1.3).
        colorScheme: ColorScheme.fromSeed(seedColor: NCColors.cherryBurgundy)
            .copyWith(
              primary: NCColors.cherryBurgundy,
              onPrimary: NCColors.pureWhite,
              primaryContainer: NCColors.rosePink,
              onPrimaryContainer: NCColors.inkBlack,
              secondary: NCColors.cocoaBrown,
              onSecondary: NCColors.pureWhite,
              secondaryContainer: NCColors.lilac,
              onSecondaryContainer: NCColors.inkBlack,
              tertiary: NCColors.moss,
              onTertiary: NCColors.pureWhite,
              error: NCColors.danger,
              onError: NCColors.pureWhite,
              errorContainer: NCColors.dangerSoft,
              onErrorContainer: NCColors.inkBlack,
              surface: NCColors.cream,
              onSurface: NCColors.bookInk,
              onSurfaceVariant: NCColors.mutedInk,
              surfaceContainerLowest: NCColors.pureWhite,
              surfaceContainerLow: NCColors.cream,
              surfaceContainer: NCColors.cream,
              surfaceContainerHigh: NCColors.backdrop,
              surfaceContainerHighest: NCColors.backdrop,
              outline: NCColors.cocoaBrown,
              outlineVariant: NCColors.botEdge,
              inverseSurface: NCColors.inkBlack,
              onInverseSurface: NCColors.cream,
              inversePrimary: NCColors.rosePink,
            ),
        scaffoldBackgroundColor: NCColors.backdrop,
      ),
      // 책 화면과 대화 상자도 같은 휴대전화 틀 안에서 열린다.
      builder: (context, child) => LookScope(
        library: widget.library,
        child: ColoredBox(
          color: NCColors.backdrop,
          child: _DeviceFrame(child: child!),
        ),
      ),
      home: CallFlow(
        aiService: widget.aiService,
        sound: _sound,
        library: widget.library,
        voice: _voice,
      ),
    );
  }
}

/// 앱 전체가 쓰는 하나의 휴대전화 틀.
///
/// - 휴대전화나 좁은 창(너비 [phoneMaxWidth] 이하)에서는 기기 화면을 그대로 꽉 채운다.
/// - 넓은 브라우저에서는 [size] 크기의 틀을 화면 가운데에 고정한다. 창이 작으면 틀 전체를
///   같은 비율로 줄여 보여 줄 뿐, 틀 안의 배치는 언제나 [size] 기준이라 화면을 옮겨도
///   너비·높이·가운데 위치가 바뀌지 않는다. 넘치는 내용은 각 화면 안에서 스크롤한다.
class _DeviceFrame extends StatelessWidget {
  const _DeviceFrame({required this.child});

  static const size = Size(430, 932);
  static const phoneMaxWidth = 480.0;
  static const _margin = 24.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    if (screen.width <= phoneMaxWidth) return child;

    final scale = math.min(
      1.0,
      math.min(
        (screen.width - _margin * 2) / size.width,
        (screen.height - _margin * 2) / size.height,
      ),
    );
    const radius = BorderRadius.all(Radius.circular(26));
    return Center(
      child: SizedBox(
        width: size.width * scale,
        height: size.height * scale,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: size,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x2426211E),
                    blurRadius: 90,
                    offset: Offset(0, 28),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                // 틀 안의 화면은 틀 크기를 기기 화면으로 안다.
                child: MediaQuery(
                  data: media.copyWith(
                    size: size,
                    padding: EdgeInsets.zero,
                    viewPadding: EdgeInsets.zero,
                    viewInsets: EdgeInsets.zero,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
