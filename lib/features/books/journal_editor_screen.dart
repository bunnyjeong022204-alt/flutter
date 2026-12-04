import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import 'journal_sheet.dart';

/// 사진 한 장을 고른다. 고르지 않으면 null.
typedef JournalPhotoPicker = Future<Uint8List?> Function();

/// 갤러리에서 사진 한 장. 기기 안에서 1000px 안쪽으로 줄여 저장소에 들어가게 한다.
Future<Uint8List?> pickJournalPhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1000,
    maxHeight: 1000,
    imageQuality: 80,
  );
  return file?.readAsBytes();
}

/// 테스트에서만 바꾼다.
@visibleForTesting
JournalPhotoPicker journalPhotoPicker = pickJournalPhoto;

enum _Tool { photo, pen, highlighter, eraser }

/// 꾸밀 곳: 글이 있는 줄 노트 쪽, 또는 같은 날짜의 그림.
enum _Target { page, picture }

/// 다이어리 한 쪽 꾸미기: 글 쪽과 그 날짜의 그림 위에 사진 스티커, 손글씨, 형광펜, 지우개를 쓴다.
/// 글 쪽의 글은 사진을 피해 흐른다. 그림 위 꾸밈은 [DailyRecord.pictureDecor] 에 따로 저장해
/// 그림(장면) 자체는 바뀌지 않는다. 사진은 날짜마다 한 장이라 글 쪽이나 그림 위 한 곳에만 붙고,
/// 그림 장수(하루 한 장)에는 들지 않는다. 저장하기 전에는 기록이 바뀌지 않는다.
class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({
    super.key,
    required this.library,
    required this.record,
    this.pickPhoto,
  });

  static const title = '꾸미기';
  static const saveLabel = '꾸민 쪽 저장';
  static const addPhotoLabel = '사진 붙이기';
  static const removePhotoLabel = '사진 빼기';
  static const onePhotoNote = '사진은 날짜마다 한 장이에요. 바꾸려면 지금 사진을 뺀 뒤 다시 붙여 주세요.';
  static const undoLabel = '되돌리기';
  static const pageTargetLabel = '글 쪽';
  static const pictureTargetLabel = '그림';
  static const pictureNote = '그림 위 꾸밈(사진 스티커·손글씨·형광펜)은 따로 저장돼요. 원래 그림은 그대로예요.';
  static const toPictureLabel = '그림 위로 옮기기';
  static const toPageLabel = '글 쪽으로 옮기기';

  static const penColors = [
    0xFF2B2622,
    0xFFE2493F,
    0xFF3F7FD6,
    0xFF3F9A5A,
    0xFFA05AD6,
  ];
  static const highlighterColors = [
    0xFFFFE45C,
    0xFFFF9FC2,
    0xFF9BE7A8,
    0xFF9BD3FF,
  ];

  /// 펜 굵기(종이 너비 기준).
  static const penSizes = [0.006, 0.010, 0.017];

  final Library library;
  final DailyRecord record;
  final JournalPhotoPicker? pickPhoto;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  late JournalLayout _layout;
  // 화면을 열 때의 사진. 저장할 때 바뀌었는지 비교한다.
  late final Uint8List? _savedPhoto;
  late Uint8List? _photo;
  late JournalLayout _picture;
  final _undo = <(JournalLayout, JournalLayout, Uint8List?)>[];

  _Tool _tool = _Tool.photo;
  _Target _target = _Target.page;
  int _penColor = JournalEditorScreen.penColors.first;
  int _hlColor = JournalEditorScreen.highlighterColors.first;
  double _penSize = JournalEditorScreen.penSizes[1];
  InkStroke? _live;
  bool _saving = false;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _layout = widget.record.journal;
    _picture = widget.record.pictureDecor;
    _savedPhoto = widget.library.photoFor(widget.record.id);
    _photo = _savedPhoto;
  }

  bool get _changed => _undo.isNotEmpty || !identical(_photo, _savedPhoto);

  String get _text => widget.library.journalShowsOriginal
      ? widget.record.originalText
      : widget.record.page.body;

  String? get _title =>
      widget.library.journalShowsOriginal ? null : widget.record.page.title;

  /// 지금 꾸미는 곳의 손글씨·형광펜.
  JournalLayout get _inked => _target == _Target.page ? _layout : _picture;
  set _inked(JournalLayout value) {
    if (_target == _Target.page) {
      _layout = value;
    } else {
      _picture = value;
    }
  }

  void _setTarget(_Target target) {
    if (target == _target || _live != null) return;
    setState(() {
      _target = target;
    });
  }

  void _remember() {
    _undo.add((_layout, _picture, _photo));
    if (_undo.length > 40) _undo.removeAt(0);
  }

  void _undoLast() {
    if (_undo.isEmpty) return;
    final (layout, picture, photo) = _undo.removeLast();
    setState(() {
      _layout = layout;
      _picture = picture;
      _photo = photo;
    });
  }

  Future<void> _addPhoto() async {
    if (_photo != null) {
      showNotice(context, JournalEditorScreen.onePhotoNote);
      return;
    }
    if (_picking) return;
    _picking = true;
    try {
      final bytes = await (widget.pickPhoto ?? journalPhotoPicker)();
      if (bytes == null || !mounted) return;
      final aspect = await _aspectOf(bytes);
      if (!mounted) return;
      if (aspect == null) {
        showNotice(context, '사진을 열지 못했어요. 다른 사진을 골라 주세요.');
        return;
      }
      _remember();
      setState(() {
        _photo = bytes;
        _inked = _inked.withPhoto(_defaultPlacement(_target, aspect));
      });
    } on Exception {
      if (mounted) showNotice(context, '사진을 열지 못했어요.');
    } finally {
      _picking = false;
    }
  }

  /// 사진의 가로세로 비율. 읽을 수 없는 사진이면 null.
  static Future<double?> _aspectOf(Uint8List bytes) async {
    try {
      final codec = await ui
          .instantiateImageCodec(bytes)
          .timeout(const Duration(seconds: 8));
      final frame = await codec.getNextFrame().timeout(
        const Duration(seconds: 8),
      );
      final aspect = frame.image.width / frame.image.height;
      frame.image.dispose();
      codec.dispose();
      return aspect.clamp(0.4, 2.5);
    } catch (_) {
      return null;
    }
  }

  void _removePhoto() {
    if (_photo == null) return;
    _remember();
    setState(() {
      _photo = null;
      _layout = _layout.withPhoto(null);
      _picture = _picture.withPhoto(null);
    });
  }

  /// 사진을 처음 놓는 자리. 글 쪽은 오른쪽 위, 그림 위는 오른쪽 위 구석에 작게.
  static PhotoPlacement _defaultPlacement(_Target target, double aspect) =>
      target == _Target.page
      ? PhotoPlacement(x: 0.48, y: 0.2, width: 0.44, aspect: aspect)
      : PhotoPlacement(x: 0.62, y: 0.06, width: 0.28, aspect: aspect);

  /// 사진이 붙어 있는 곳. 사진은 날짜마다 한 장이라 글 쪽이나 그림 위 한 곳에만 있다.
  _Target? get _photoTarget => _layout.photo != null
      ? _Target.page
      : _picture.photo != null
      ? _Target.picture
      : null;

  /// 한 장의 사진을 글 쪽과 그림 위 사이에서 옮긴다. 사진 자체는 그대로다.
  void _movePhotoTo(_Target target) {
    final from = _photoTarget;
    if (from == null || from == target) return;
    final aspect = (from == _Target.page ? _layout : _picture).photo!.aspect;
    _remember();
    setState(() {
      _layout = _layout.withPhoto(
        target == _Target.page ? _defaultPlacement(target, aspect) : null,
      );
      _picture = _picture.withPhoto(
        target == _Target.picture ? _defaultPlacement(target, aspect) : null,
      );
    });
  }

  /// 그림 칸의 세로/가로 비율. 그림 위 사진을 그림 밖으로 밀어내지 않는 데 쓴다.
  double _pictureRatio = 2 / 3;

  void _movePhoto(PhotoPlacement next) {
    setState(() => _inked = _inked.withPhoto(next));
  }

  ({double x, double y}) _point(Offset local, double width) =>
      (x: local.dx / width, y: local.dy / width);

  void _startStroke(Offset local, double width) {
    if (_tool == _Tool.eraser) {
      _remember();
      _eraseFrom = null;
      _erase(local, width);
      return;
    }
    final highlighter = _tool == _Tool.highlighter;
    setState(() {
      _live = InkStroke(
        highlighter: highlighter,
        color: highlighter ? _hlColor : _penColor,
        size: highlighter ? 0.034 : _penSize,
        points: [_point(local, width)],
      );
    });
  }

  void _extendStroke(Offset local, double width) {
    if (_tool == _Tool.eraser) {
      _erase(local, width);
      return;
    }
    final live = _live;
    if (live == null) return;
    final p = _point(local, width);
    final last = live.points.last;
    if ((p.x - last.x).abs() + (p.y - last.y).abs() < 0.003) return;
    setState(() {
      _live = InkStroke(
        highlighter: live.highlighter,
        color: live.color,
        size: live.size,
        points: [...live.points, p],
      );
    });
  }

  void _endStroke() {
    final live = _live;
    if (live == null) return;
    _remember();
    setState(() {
      _inked = _inked.withStrokes([..._inked.strokes, live]);
      _live = null;
    });
  }

  /// 지우개가 바로 앞에 있던 자리. 빠르게 문질러도 그 사이를 건너뛰지 않는다.
  ({double x, double y})? _eraseFrom;

  void _erase(Offset local, double width) {
    final p = _point(local, width);
    final from = _eraseFrom ?? p;
    _eraseFrom = p;
    const reach = 0.025;
    final kept = [
      for (final s in _inked.strokes)
        if (!_touches(s, from, p, reach + s.size / 2)) s,
    ];
    if (kept.length != _inked.strokes.length) {
      setState(() => _inked = _inked.withStrokes(kept));
    }
  }

  /// 획의 선분 하나라도 지우개가 지나간 선분에 [reach] 보다 가까우면 닿은 것이다.
  static bool _touches(
    InkStroke stroke,
    ({double x, double y}) a,
    ({double x, double y}) b,
    double reach,
  ) {
    final pts = stroke.points;
    if (pts.length == 1) return _distanceToSegment(pts.first, a, b) < reach;
    for (var i = 1; i < pts.length; i++) {
      final c = pts[i - 1], d = pts[i];
      if (_crosses(a, b, c, d)) return true;
      final near = [
        _distanceToSegment(a, c, d),
        _distanceToSegment(b, c, d),
        _distanceToSegment(c, a, b),
        _distanceToSegment(d, a, b),
      ].reduce(math.min);
      if (near < reach) return true;
    }
    return false;
  }

  static bool _crosses(
    ({double x, double y}) a,
    ({double x, double y}) b,
    ({double x, double y}) c,
    ({double x, double y}) d,
  ) {
    double side(
      ({double x, double y}) p,
      ({double x, double y}) q,
      ({double x, double y}) r,
    ) => (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x);
    final d1 = side(c, d, a), d2 = side(c, d, b);
    final d3 = side(a, b, c), d4 = side(a, b, d);
    return d1 * d2 < 0 && d3 * d4 < 0;
  }

  static double _distanceToSegment(
    ({double x, double y}) q,
    ({double x, double y}) a,
    ({double x, double y}) b,
  ) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0
        ? 0.0
        : (((q.x - a.x) * dx + (q.y - a.y) * dy) / len2).clamp(0.0, 1.0);
    final px = a.x + t * dx - q.x, py = a.y + t * dy - q.y;
    return math.sqrt(px * px + py * py);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final record = widget.library.recordById(widget.record.id) ?? widget.record;
    var ok = true;
    if (!identical(_photo, _savedPhoto)) {
      ok = await widget.library.setPhoto(record.id, _photo);
    }
    if (ok) {
      ok = await widget.library.save(
        record.copyWith(
          journal: _layout,
          pictureDecor: _picture,
          updatedAt: DateTime.now(),
        ),
      );
    }
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
      showNotice(context, '저장하지 못했어요. 사진이 너무 크면 이 기기 저장 공간이 모자랄 수 있어요.');
    }
  }

  Future<void> _cancel() async {
    if (_changed) {
      final leave = await confirmAction(
        context,
        message: '꾸민 내용을 버릴까요? 저장해 둔 다이어리는 그대로예요.',
        action: '버리기',
        danger: true,
      );
      if (!leave || !mounted) return;
    }
    Navigator.pop(context, false);
  }

  Widget _photoHandles(double width) {
    final p = _inked.photo!;
    final active = _tool == _Tool.photo;
    return Positioned(
      left: p.x * width,
      top: p.y * width,
      width: p.width * width,
      height: p.height * width,
      child: IgnorePointer(
        ignoring: !active,
        child: Transform.rotate(
          angle: p.rotation,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 사진을 끌어 옮긴다.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (_) => _remember(),
                  onPanUpdate: (d) {
                    final c = math.cos(p.rotation), s = math.sin(p.rotation);
                    final dx = (d.delta.dx * c - d.delta.dy * s) / width;
                    final dy = (d.delta.dx * s + d.delta.dy * c) / width;
                    final cur = _inked.photo!;
                    _movePhoto(
                      cur.copyWith(
                        x: (cur.x + dx).clamp(
                          -cur.width * 0.3,
                          1 - cur.width * 0.7,
                        ),
                        y: _target == _Target.page
                            ? (cur.y + dy).clamp(0.0, 3.0)
                            : (cur.y + dy).clamp(
                                -cur.height * 0.3,
                                _pictureRatio - cur.height * 0.7,
                              ),
                      ),
                    );
                  },
                  child: Semantics(
                    label: '사진 옮기기',
                    child: active
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: NCColors.cherryBurgundy,
                                width: 1.5,
                              ),
                            ),
                          )
                        : const SizedBox.expand(),
                  ),
                ),
              ),
              if (active) ...[
                // 오른쪽 아래: 크기
                Positioned(
                  right: -16,
                  bottom: -16,
                  child: _Handle(
                    icon: Icons.open_in_full_rounded,
                    label: '사진 크기 바꾸기',
                    onStart: _remember,
                    onDrag: (d) {
                      final cur = _inked.photo!;
                      final grow = (d.dx + d.dy) / 2 / width;
                      _movePhoto(
                        cur.copyWith(
                          width: (cur.width + grow).clamp(0.18, 0.9),
                        ),
                      );
                    },
                  ),
                ),
                // 왼쪽 아래: 돌리기
                Positioned(
                  left: -16,
                  bottom: -16,
                  child: _Handle(
                    icon: Icons.rotate_right_rounded,
                    label: '사진 돌리기',
                    onStart: _remember,
                    onDrag: (d) {
                      final cur = _inked.photo!;
                      _movePhoto(
                        cur.copyWith(
                          rotation: (cur.rotation + d.dx / 120).clamp(
                            -math.pi / 4,
                            math.pi / 4,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolButton(_Tool tool, IconData icon, String label) {
    final on = _tool == tool;
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _tool = tool),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: on ? NCColors.cocoaBrown : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: on ? Colors.white : NCColors.cocoaBrown,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: NCBookText.small.copyWith(
                    color: on ? Colors.white : NCColors.cocoaBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _swatch(int color, bool selected, VoidCallback onTap, String label) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: Color(color),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? NCColors.cocoaBrown : Colors.white,
              width: selected ? 3 : 2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _options() {
    return switch (_tool) {
      _Tool.photo => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          if (_photo == null)
            OutlinedButton.icon(
              onPressed: _addPhoto,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: const Text(JournalEditorScreen.addPhotoLabel),
            )
          else ...[
            // 사진은 날짜마다 한 장. 다른 곳에 붙어 있으면 이리로 옮길 수 있다.
            if (_photoTarget != _target)
              OutlinedButton.icon(
                onPressed: () => _movePhotoTo(_target),
                icon: const Icon(Icons.swap_vert_rounded, size: 18),
                label: Text(
                  _target == _Target.picture
                      ? JournalEditorScreen.toPictureLabel
                      : JournalEditorScreen.toPageLabel,
                ),
              ),
            OutlinedButton.icon(
              onPressed: _removePhoto,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text(JournalEditorScreen.removePhotoLabel),
            ),
          ],
        ],
      ),
      _Tool.pen => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (i, c) in JournalEditorScreen.penColors.indexed)
            _swatch(
              c,
              _penColor == c,
              () => setState(() => _penColor = c),
              '펜 색 ${i + 1}',
            ),
          const SizedBox(width: 10),
          for (final (i, z) in JournalEditorScreen.penSizes.indexed)
            Semantics(
              button: true,
              selected: _penSize == z,
              label: ['가는 펜', '보통 펜', '굵은 펜'][i],
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => setState(() => _penSize = z),
                child: Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _penSize == z
                          ? NCColors.cocoaBrown
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Container(
                    width: 4.0 + i * 4,
                    height: 4.0 + i * 4,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2B2622),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      _Tool.highlighter => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (i, c) in JournalEditorScreen.highlighterColors.indexed)
            _swatch(
              c,
              _hlColor == c,
              () => setState(() => _hlColor = c),
              '형광펜 색 ${i + 1}',
            ),
        ],
      ),
      _Tool.eraser => const Center(
        child: Text('지우고 싶은 손글씨·형광펜을 문질러 주세요.', style: NCBookText.small),
      ),
    };
  }

  /// 같은 날짜의 그림과 그 위의 꾸밈. 그림 칸 위에서 그린다.
  Widget _pictureCanvas() {
    final page =
        (widget.library.recordById(widget.record.id) ?? widget.record).page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PictureSpread(
          scene: page.scene,
          seed: page.seed,
          style: page.style,
          label: '${page.title} ${page.style.label} 그림',
          overlay: LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth;
              _pictureRatio = box.maxHeight / width;
              final layer = PictureDecorLayer(
                decor: _picture,
                photo: _photo,
                liveStroke: _live,
              );
              if (_tool == _Tool.photo) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    layer,
                    if (_picture.photo != null && _photo != null)
                      _photoHandles(width),
                  ],
                );
              }
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (d) => _startStroke(d.localPosition, width),
                onPanUpdate: (d) => _extendStroke(d.localPosition, width),
                onPanEnd: (_) => _endStroke(),
                onPanCancel: _endStroke,
                child: MouseRegion(
                  cursor: SystemMouseCursors.precise,
                  child: layer,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          JournalEditorScreen.pictureNote,
          textAlign: TextAlign.center,
          style: NCBookText.small,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final drawing = _tool != _Tool.photo;
    // 다이어리의 일지·그림과 같이 에이투지체로 쓴다.
    return A2zScope(
      child: BookScaffold(
        title: JournalEditorScreen.title,
        backLabel: '취소',
        onBack: _cancel,
        action: IconButton(
          tooltip: JournalEditorScreen.undoLabel,
          onPressed: _undo.isEmpty ? null : _undoLast,
          icon: const Icon(Icons.undo_rounded),
          color: NCColors.cocoaBrown,
        ),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: drawing ? const NeverScrollableScrollPhysics() : null,
                padding: const EdgeInsets.fromLTRB(
                  BookScaffold.edge,
                  8,
                  BookScaffold.edge,
                  16,
                ),
                child: _target == _Target.picture
                    ? _pictureCanvas()
                    : LayoutBuilder(
                        builder: (context, box) {
                          final width = box.maxWidth;
                          final sheet = JournalSheet(
                            date: koreanDate(widget.record.date),
                            title: _title,
                            text: _text,
                            layout: _layout,
                            photo: _photo,
                            liveStroke: _target == _Target.page ? _live : null,
                            photoOverlay:
                                _photo == null || _layout.photo == null
                                ? null
                                : _photoHandles,
                          );
                          if (!drawing) return sheet;
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (d) =>
                                _startStroke(d.localPosition, width),
                            onPanUpdate: (d) =>
                                _extendStroke(d.localPosition, width),
                            onPanEnd: (_) => _endStroke(),
                            onPanCancel: _endStroke,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.precise,
                              child: sheet,
                            ),
                          );
                        },
                      ),
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(
                  BookScaffold.edge,
                  0,
                  BookScaffold.edge,
                  10,
                ),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: NCColors.cream,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: NCColors.botEdge),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<_Target>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: _Target.page,
                            label: Text(JournalEditorScreen.pageTargetLabel),
                          ),
                          ButtonSegment(
                            value: _Target.picture,
                            label: Text(JournalEditorScreen.pictureTargetLabel),
                          ),
                        ],
                        selected: {_target},
                        onSelectionChanged: (picked) =>
                            _setTarget(picked.first),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(height: 44, child: Center(child: _options())),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _toolButton(_Tool.photo, Icons.photo_outlined, '사진'),
                        _toolButton(_Tool.pen, Icons.edit_outlined, '글씨'),
                        _toolButton(
                          _Tool.highlighter,
                          Icons.border_color_outlined,
                          '형광펜',
                        ),
                        _toolButton(
                          _Tool.eraser,
                          Icons.cleaning_services_outlined,
                          '지우개',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(
                          _saving ? '저장 중…' : JournalEditorScreen.saveLabel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 사진 모서리의 동그란 손잡이.
class _Handle extends StatelessWidget {
  const _Handle({
    required this.icon,
    required this.label,
    required this.onStart,
    required this.onDrag,
  });

  final IconData icon;
  final String label;
  final VoidCallback onStart;
  final ValueChanged<Offset> onDrag;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => onStart(),
        onPanUpdate: (d) => onDrag(d.delta),
        child: Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: NCColors.cocoaBrown,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 4)],
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}
