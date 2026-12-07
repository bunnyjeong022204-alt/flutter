import 'dart:async';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import 'decor_catalog.dart';
import 'decor_choices.dart';
import 'decor_panel.dart';
import 'photo_mood.dart';

/// 사진 한 장을 고른다. 고르지 않으면 null.
typedef PhotoPicker = Future<DecorPhoto?> Function();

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

/// 패널이 사진을 고를 때 쓰는 방법. 테스트에서만 바꾼다.
@visibleForTesting
PhotoPicker photoPicker = pickGalleryPhoto;

/// 갤러리에서 사진 한 장. 이 기기 안에서만 읽는다.
Future<DecorPhoto?> pickGalleryPhoto() async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  // 사진은 이 기기 안에서 색감과 밝기만 읽는다. 서버로 보내지 않는다.
  return DecorPhoto(
    name: file.name,
    bytes: bytes,
    mood: await readPhotoMood(bytes),
  );
}

/// 다시 그리기 꾸미기 패널을 연다. 적용하면 새 그림을, 취소하거나 닫으면 null을 돌려준다.
/// 대화창의 그림 테마와 같은 칸을 쓰고, [initial] (대화 중에 고른 테마)에서 시작한다.
Future<DecorResult?> showDecorateSheet(
  BuildContext context, {
  required PictureStyle style,
  required int seed,
  required SceneDrawer draw,
  DecorChoices? initial,
  PhotoPicker? pickPhoto,
}) {
  return showModalBottomSheet<DecorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NCColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (_) => DecorateSheet(
      style: style,
      seed: seed,
      draw: draw,
      initial: initial,
      pickPhoto: pickPhoto ?? photoPicker,
    ),
  );
}

class DecorateSheet extends StatefulWidget {
  const DecorateSheet({
    super.key,
    required this.style,
    required this.seed,
    required this.draw,
    required this.pickPhoto,
    this.initial,
  });

  static const onePhotoNotice = '사진은 하나만 첨부할 수 있어요.';
  static const photoFailedNotice = '사진을 열지 못했어요.';

  /// 지금 페이지의 화풍. 새 그림도 같은 화풍으로 보여준다.
  final PictureStyle style;
  final int seed;
  final SceneDrawer draw;
  final PhotoPicker pickPhoto;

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

  DecorPhoto? _photo;
  String? _photoNotice;
  bool _picking = false;
  DecorPreviewState _preview = const PreviewEmpty();
  GeneratedScene? _made;
  late int _seed = widget.seed;

  bool get _drawing => _preview is PreviewDrawing;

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
        Navigator.pop(context);
      case 'draw':
        unawaited(_draw(DecorChoices.fromData(action.context)));
      case 'apply':
        final made = _made;
        if (made == null || _drawing) return;
        Navigator.pop(
          context,
          DecorResult(scene: made.scene, seed: _seed, isMock: made.isMock),
        );
    }
  }

  Future<void> _draw(DecorChoices choices) async {
    if (_drawing) return;
    setState(() {
      _preview = const PreviewDrawing();
      _made = null;
    });
    try {
      var made = await widget.draw(choices);
      if (!mounted) return;
      // 고른 참고 사진이 있으면 그 색감과 밝기를 새 그림에 입힌다.
      if (_photo?.mood case final mood?) {
        made = GeneratedScene(mood.applyTo(made.scene), isMock: made.isMock);
      }
      setState(() {
        _made = made;
        _seed++;
        _preview = PreviewReady(
          scene: made.scene,
          seed: _seed,
          style: widget.style,
        );
      });
    } on AiException catch (e) {
      if (mounted) setState(() => _preview = PreviewFailed(e.message));
    }
  }

  Future<void> _addPhoto() async {
    if (_picking) return;
    if (_photo != null) {
      setState(() => _photoNotice = DecorateSheet.onePhotoNotice);
      return;
    }
    _picking = true;
    try {
      final picked = await widget.pickPhoto();
      if (!mounted || picked == null) return;
      setState(() {
        // 고르는 사이 한 장이 들어왔으면 받지 않는다.
        if (_photo != null) {
          _photoNotice = DecorateSheet.onePhotoNotice;
        } else {
          _photo = picked;
          _photoNotice = null;
        }
      });
    } on Exception {
      if (mounted) {
        setState(() => _photoNotice = DecorateSheet.photoFailedNotice);
      }
    } finally {
      _picking = false;
    }
  }

  void _removePhoto() => setState(() {
    _photo = null;
    _photoNotice = null;
  });

  bool _canRun(String kind) => switch (kind) {
    'cancel' => true,
    'draw' => !_drawing,
    'apply' => !_drawing && _made != null,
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
              photo: _photo,
              onAddPhoto: _addPhoto,
              onRemovePhoto: _removePhoto,
              photoNotice: _photoNotice,
              preview: _preview,
              canRun: _canRun,
              child: surface == null
                  ? const SizedBox.shrink()
                  : A2uiSurface(key: ObjectKey(surface), surface: surface),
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
