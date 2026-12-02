import 'package:material_ui/material_ui.dart';

import '../app/theme/colors.dart';
import '../app/theme/textures.dart';

/// 통화 화면 밖에서 쓰는 글자 모양(느좋체).
abstract final class NCBookText {
  static const heading = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: Color(0xFF3C3035),
  );
  static const title = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: Color(0xFF3C3035),
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.75,
    color: Color(0xFF3C3035),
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
class BookScaffold extends StatelessWidget {
  const BookScaffold({
    super.key,
    required this.title,
    required this.child,
    required this.backLabel,
    required this.onBack,
    this.action,
  });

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
                padding: const EdgeInsets.fromLTRB(6, 10, 14, 6),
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
