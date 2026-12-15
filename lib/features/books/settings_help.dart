import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../widgets/paper_page.dart';

/// 설정 카드의 설명. 화면에는 글 대신 실제 앱을 녹화한 GIF 를 ? 버튼으로 보여 준다
/// (2026-12-15 사용자 요청). [text] 는 화면 읽기 프로그램이 읽는 설명이고,
/// GIF 를 읽지 못할 때만 화면에 글로 보인다.
class SettingsHelp {
  const SettingsHelp(this.title, this.gif, this.text);

  final String title;

  /// `assets/help/` 의 GIF.
  final String gif;
  final String text;

  String get asset => 'assets/help/$gif';
}

/// 카드 제목 줄: 제목과 오른쪽의 ? 버튼.
class SettingsCardTitle extends StatelessWidget {
  const SettingsCardTitle(this.title, {super.key, this.help, this.style});

  final String title;
  final SettingsHelp? help;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: style ?? NCBookText.title)),
        if (help case final help?) SettingsHelpButton(help),
      ],
    );
  }
}

/// 누르면 설명 GIF 를 띄운다.
class SettingsHelpButton extends StatelessWidget {
  const SettingsHelpButton(this.help, {super.key});

  static const tooltip = '도움말 보기';

  final SettingsHelp help;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: ValueKey('help-${help.gif}'),
      tooltip: '${help.title} $tooltip',
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      color: NCColors.mutedInk,
      icon: const Icon(Icons.help_outline_rounded),
      onPressed: () => showSettingsHelp(context, help),
    );
  }
}

Future<void> showSettingsHelp(BuildContext context, SettingsHelp help) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: NCColors.cream,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(help.title, style: NCBookText.title)),
                  IconButton(
                    tooltip: '닫기',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.7,
                    ),
                    child: Image.asset(
                      help.asset,
                      fit: BoxFit.contain,
                      semanticLabel: help.text,
                      gaplessPlayback: true,
                      // GIF 를 읽지 못하면 설명을 잃지 않도록 글로 보여 준다.
                      errorBuilder: (context, _, _) =>
                          Text(help.text, style: NCBookText.small),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
