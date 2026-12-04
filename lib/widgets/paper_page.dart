import 'package:material_ui/material_ui.dart';

import '../app/theme/colors.dart';
import '../app/theme/textures.dart';

/// 통화 화면 밖에서 쓰는 글자 모양. 글꼴은 앱 기본인 에이투지체다.
abstract final class NCBookText {
  static const title = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: NCColors.bookInk,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.75,
    color: NCColors.bookInk,
  );
  static const small = TextStyle(
    fontSize: 13,
    height: 1.5,
    color: NCColors.mutedInk,
  );
}

/// 한 장의 종이.
class PaperPage extends StatelessWidget {
  const PaperPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: NCTextures.paper(
        color: NCColors.cream,
        border: Border.all(color: NCColors.botEdge),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2A4A463E),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// 통화 화면 밖 화면의 바탕: 민트 종이, 위쪽 제목 줄.
/// 오늘의 페이지와 다이어리 화면이 쓰는 머리줄과 바탕.
/// 모든 화면의 내용은 좌우 [edge] 여백 안에 서고, 머리줄의 뒤로 가기 화살표도 같은 선에 맞춘다.
class BookScaffold extends StatelessWidget {
  const BookScaffold({
    super.key,
    required this.title,
    required this.child,
    required this.backLabel,
    required this.onBack,
    this.action,
  });

  /// 화면 가장자리에서 내용까지의 여백.
  static const edge = 20.0;

  final String title;
  final Widget child;
  final String backLabel;
  final VoidCallback onBack;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                // 아이콘 단추는 그림 둘레에 12px 여백이 있어, 화살표가 [edge] 선에 오도록 그만큼 덜 띄운다.
                padding: const EdgeInsets.fromLTRB(edge - 12, 10, edge - 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: backLabel,
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: NCColors.cocoaBrown,
                    ),
                    Expanded(child: Text(title, style: NCBookText.title)),
                    ?action,
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// 되돌릴 수 없는 일을 하기 전에 묻는다.
Future<bool> confirmAction(
  BuildContext context, {
  required String message,
  required String action,
  bool danger = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: NCColors.cream,
      content: Text(message, style: NCBookText.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('취소'),
        ),
        FilledButton(
          // 지우거나 버리는 일은 주요 행동(버건디)이 아니라 위험 색으로 보여 준다.
          style: danger
              ? FilledButton.styleFrom(
                  backgroundColor: NCColors.danger,
                  foregroundColor: NCColors.pureWhite,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return answer ?? false;
}

void showNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
}

String koreanDate(DateTime at) {
  const days = ['월', '화', '수', '목', '금', '토', '일'];
  return '${at.year}년 ${at.month}월 ${at.day}일 ${days[at.weekday - 1]}요일';
}
