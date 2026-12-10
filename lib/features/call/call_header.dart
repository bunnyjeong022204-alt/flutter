import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/typography.dart';
import '../../services/sound_service.dart';

/// 상단: [날짜] [모양 아이콘] [일기 끝]. 서비스 이름은 넣지 않는다.
class CallHeader extends StatelessWidget {
  const CallHeader({
    super.key,
    required this.date,
    required this.onPickDate,
    required this.onLook,
    required this.onMakePage,
    required this.sound,
  });

  /// 모양 아이콘의 스크린리더 설명과 툴팁. 화면에는 글자 없이 아이콘만 보인다.
  /// 누르면 캐릭터와 대화창 배경을 고른다(2026-12-10 사용자 요청: 그림 테마 대신).
  static const lookLabel = '캐릭터, 대화창 배경, 저장할 다이어리 고르기';

  /// 오늘의 페이지로 가는 단추(2026-12-10 '페이지 만들기'에서 바꿈). 저장은 하지 않는다.
  static const makePageLabel = '일기 끝';
  static const dateHelp = '날짜';

  /// 이 대화로 만들 기록의 날짜.
  final DateTime date;
  final VoidCallback onPickDate;

  /// 캐릭터·대화창 배경 고르기를 연다.
  final VoidCallback onLook;

  /// 대화를 마치고 오늘의 페이지로 간다. 여기서는 저장하지 않는다.
  final VoidCallback onMakePage;
  final SoundController sound;

  static const _ink = Color(0xFFF4F0E8);

  /// '12월 4일 (금)'. 머리줄이 좁아 연도는 뺀다.
  static String shortDate(DateTime at) {
    const days = ['월', '화', '수', '목', '금', '토', '일'];
    return '${at.month}월 ${at.day}일 (${days[at.weekday - 1]})';
  }

  @override
  Widget build(BuildContext context) {
    final light = TextButton.styleFrom(
      foregroundColor: _ink,
      minimumSize: const Size(40, 40),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
    );
    return Container(
      color: const Color(0x14FFFFFF),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 73,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            // 좁은 화면이나 큰 글자 설정에서는 머리줄 전체가 줄어든다.
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  // 아주 좁으면 최소 폭으로 그린 뒤 줄여 보인다.
                  width: box.maxWidth < 336 ? 336 : box.maxWidth,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Semantics(
                            label: '$dateHelp ${date.year}년 ${shortDate(date)}',
                            button: true,
                            excludeSemantics: true,
                            child: TextButton.icon(
                              onPressed: onPickDate,
                              style: light,
                              icon: const Icon(
                                Icons.calendar_month_rounded,
                                size: 18,
                              ),
                              label: Text(
                                shortDate(date),
                                overflow: TextOverflow.ellipsis,
                                style: NCText.timer.copyWith(
                                  color: _ink,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // 글자 없이 아이콘만. 설명은 스크린리더·툴팁에 남긴다.
                      Semantics(
                        button: true,
                        label: lookLabel,
                        onTap: onLook,
                        excludeSemantics: true,
                        child: IconButton(
                          onPressed: onLook,
                          tooltip: lookLabel,
                          color: _ink,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 22),
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        onPressed: onMakePage,
                        style: FilledButton.styleFrom(
                          backgroundColor: NCColors.cherryBurgundy,
                          minimumSize: const Size(56, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        child: const Text(makePageLabel, style: NCText.button),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
