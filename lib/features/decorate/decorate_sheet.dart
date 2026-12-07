import 'dart:async';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../widgets/paper_page.dart';
import '../../services/ai_service.dart';
import 'decor_catalog.dart';
import 'decor_choices.dart';
import 'decor_panel.dart';

/// 고른 조건으로 새 장면을 받는다.
typedef SceneDrawer = Future<GeneratedScene> Function(DecorChoices choices);

/// 적용하기로 한 새 그림.
class DecorResult {
  const DecorResult({
    required this.scene,
    required this.seed,
    required this.isMock,
  });

  final SceneSpec scene;
  final int seed;
  final bool isMock;
}

/// 그림 다시 만들기 패널을 연다. 대화창의 그림 테마와 같은 칸을 쓰고, [initial] (대화 중에 고른 테마)에서
/// 시작한다. 참고 사진·미리보기 없이 ‘이대로 다시 그리기’를 누르면 새 그림을 돌려준다(2026-12-07 사용자 요청).
/// 취소하거나 닫으면 null 이고 지금 그림이 그대로다.
Future<DecorResult?> showDecorateSheet(
  BuildContext context, {
  required PictureStyle style,
  required int seed,
  required SceneDrawer draw,
  DecorChoices? initial,
}) {
  return showModalBottomSheet<DecorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NCColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (_) =>
        DecorateSheet(style: style, seed: seed, draw: draw, initial: initial),
  );
}

class DecorateSheet extends StatefulWidget {
  const DecorateSheet({
    super.key,
    required this.style,
    required this.seed,
    required this.draw,
    this.initial,
  });

  static const drawingText = '새 그림을 수놓는 중…';

  /// 지금 페이지의 화풍. 새 그림도 같은 화풍이다.
  final PictureStyle style;
  final int seed;
  final SceneDrawer draw;

  /// 처음 채워 둘 그림 테마. 없으면 기본값에서 시작한다.
  final DecorChoices? initial;

  @override
  State<DecorateSheet> createState() => _DecorateSheetState();
}

class _DecorateSheetState extends State<DecorateSheet> {
  final _processor = MessageProcessor<ComponentImplementation>(
    catalogs: [DecorCatalog.build()],
  );
  final _subscriptions = <Subscription>[];
  SurfaceModel<ComponentImplementation>? _surface;

  bool _drawing = false;
  String? _failed;

  @override
  void initState() {
    super.initState();
    _subscriptions.add(
      _processor.model.onSurfaceCreated.subscribe((surface) {
        _surface = surface;
        _subscriptions.add(surface.onAction.subscribe(_onAction));
      }),
    );
    _processor.processMessages(DecorPanel.messages(initial: widget.initial));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.unsubscribe();
    }
    _processor.dispose();
    super.dispose();
  }

  void _onAction(A2uiRendererAction action) {
    switch (action.name) {
      case 'cancel':
        if (!_drawing) Navigator.pop(context);
      case 'draw':
        unawaited(_draw(DecorChoices.fromData(action.context)));
    }
  }

  /// 그리면 바로 새 그림으로 닫는다. 실패하면 패널에 남아 알린다.
  Future<void> _draw(DecorChoices choices) async {
    if (_drawing) return;
    setState(() {
      _drawing = true;
      _failed = null;
    });
    try {
      final made = await widget.draw(choices);
      if (!mounted) return;
      Navigator.pop(
        context,
        DecorResult(
          scene: made.scene,
          seed: widget.seed + 1,
          isMock: made.isMock,
        ),
      );
    } on AiException catch (e) {
      if (mounted) {
        setState(() {
          _drawing = false;
          _failed = '${e.message} 지금 그림은 그대로예요.';
        });
      }
    }
  }

  bool _canRun(String kind) => switch (kind) {
    'cancel' => !_drawing,
    'draw' => !_drawing,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final surface = _surface;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) => SingleChildScrollView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: DecorHost(
              photo: null,
              onAddPhoto: () {},
              onRemovePhoto: () {},
              photoNotice: null,
              preview: const PreviewEmpty(),
              canRun: _canRun,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (surface != null)
                    A2uiSurface(key: ObjectKey(surface), surface: surface),
                  if (_drawing)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Row(
                        children: [
                          SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text(
                            DecorateSheet.drawingText,
                            style: NCBookText.small,
                          ),
                        ],
                      ),
                    ),
                  if (_failed case final message?)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
                          style: NCBookText.small.copyWith(
                            color: NCColors.danger,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 대화창의 그림 테마 패널을 연다. 꾸미기 패널과 같은 A2UI 칸을 쓰지만,
/// 그림을 그리지 않고 고른 값만 돌려준다. 취소하거나 닫으면 null.
Future<DecorChoices?> showThemeSheet(
  BuildContext context, {
  DecorChoices? initial,
}) {
  return showModalBottomSheet<DecorChoices>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NCColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (_) => ThemeSheet(initial: initial),
  );
}

class ThemeSheet extends StatefulWidget {
  const ThemeSheet({super.key, this.initial});

  /// 앞서 고른 테마. 없으면 기본값에서 시작한다.
  final DecorChoices? initial;

  @override
  State<ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<ThemeSheet> {
  final _processor = MessageProcessor<ComponentImplementation>(
    catalogs: [DecorCatalog.build()],
  );
  final _subscriptions = <Subscription>[];
  SurfaceModel<ComponentImplementation>? _surface;

  @override
  void initState() {
    super.initState();
    _subscriptions.add(
      _processor.model.onSurfaceCreated.subscribe((surface) {
        _surface = surface;
        _subscriptions.add(surface.onAction.subscribe(_onAction));
      }),
    );
    _processor.processMessages(
      DecorPanel.messages(theme: true, initial: widget.initial),
    );
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.unsubscribe();
    }
    _processor.dispose();
    super.dispose();
  }

  void _onAction(A2uiRendererAction action) {
    switch (action.name) {
      case 'cancel':
        Navigator.pop(context);
      case 'save':
        Navigator.pop(context, DecorChoices.fromData(action.context));
    }
  }

  static bool _canRun(String kind) => kind == 'cancel' || kind == 'save';

  @override
  Widget build(BuildContext context) {
    final surface = _surface;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) => SingleChildScrollView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: DecorHost(
              photo: null,
              onAddPhoto: () {},
              onRemovePhoto: () {},
              photoNotice: null,
              preview: const PreviewEmpty(),
              canRun: _canRun,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (surface != null)
                    A2uiSurface(key: ObjectKey(surface), surface: surface),
                  const SizedBox(height: 10),
                  Text(
                    DecorPanel.themeHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
