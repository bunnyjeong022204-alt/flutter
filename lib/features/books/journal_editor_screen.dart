import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import 'diary_page.dart';
import '../../services/analytics.dart';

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

/// 다이어리 한 쪽 꾸미기: 날짜·그림·글이 이어진 한 쪽 전체 위에 사진 스티커, 손글씨, 형광펜,
/// 지우개를 한꺼번에 쓴다(2026-12-04 사용자 요청: 글과 그림을 따로 꾸미지 않는다).
/// 꾸밈은 [DailyRecord.pageDecor] 에 쪽 좌표로 저장하고, 그림(장면)과 글 자체는 바뀌지 않는다.
/// 예전에 글 쪽·그림에 따로 둔 꾸밈은 같은 자리로 옮겨 와 함께 고칠 수 있다. 글은 사진을 피해
/// 흐른다. 사진은 개수 제한 없이 붙고 그림 장수(하루 한 장)에는 들지 않는다. 저장하기 전에는
/// 기록이 바뀌지 않는다.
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

  /// 사진은 개수 제한 없이 붙인다(2026-12-11 사용자 결정). 저장 공간이 모자라면 이 안내를 보인다.
  static const photoSpaceNote =
      '사진을 저장할 공간이 모자라요. 이 브라우저의 저장 공간을 비우거나 더 작은 사진을 골라 주세요.';
  static const undoLabel = '되돌리기';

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

  /// 펜 굵기(쪽 너비 기준).
  static const penSizes = [0.006, 0.010, 0.017];

  final Library library;
  final DailyRecord record;
  final JournalPhotoPicker? pickPhoto;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  /// 쪽 전체의 꾸밈(쪽 좌표). 쪽 너비를 처음 잴 때 저장된 꾸밈을 불러 온다.
  JournalLayout? _loaded;
  JournalLayout get _decor => _loaded ?? const JournalLayout();
  set _decor(JournalLayout value) => _loaded = value;

  final _undo = <JournalLayout>[];

  /// 손잡이가 붙은(고른) 사진의 이름. 사진을 누르면 고른다.
  String? _selected;

  _Tool _tool = _Tool.photo;
  int _penColor = JournalEditorScreen.penColors.first;
  int _hlColor = JournalEditorScreen.highlighterColors.first;
  double _penSize = JournalEditorScreen.penSizes[1];
  InkStroke? _live;
  bool _saving = false;
  bool _picking = false;

  /// 마지막으로 잰 쪽 너비.
  double _pageWidth = 360;

  DailyRecord get _record =>
      widget.library.recordById(widget.record.id) ?? widget.record;

  bool get _changed => _undo.isNotEmpty;

  /// 지금 쪽에 붙은 사진들의 바이트. 이 기기 저장소에서 읽는다.
  Map<String, Uint8List> get _photos => {
    for (final id in [for (final p in _decor.photos) ?p.id])
      id: ?widget.library.photoById(id),
  };

  void _remember() {
    _undo.add(_decor);
    if (_undo.length > 40) _undo.removeAt(0);
  }

  void _undoLast() {
    if (_undo.isEmpty) return;
    final decor = _undo.removeLast();
    setState(() {
      _decor = decor;
      if (!decor.photos.any((p) => p.id == _selected)) _selected = null;
    });
  }

  Future<void> _addPhoto() async {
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
      // 사진은 이 기기(IndexedDB)에만 둔다. 공간이 모자라면 붙이지 않고 알린다.
      final id = await widget.library.savePhoto(bytes);
      if (!mounted) return;
      if (id == null) {
        showNotice(context, JournalEditorScreen.photoSpaceNote);
        return;
      }
      _remember();
      // 처음에는 글이 시작하는 곳 오른쪽에 둔다. 여러 장이면 조금씩 아래로 비켜 놓는다.
      // 끌어서 쪽 어디로든 옮길 수 있다.
      final count = _decor.photos.length;
      final top = PageGeometry(_pageWidth).textTop + 0.04 + (count % 6) * 0.05;
      setState(() {
        _decor = _decor.withPhotos([
          ..._decor.photos,
          PhotoPlacement(
            x: 0.5 - (count % 6) * 0.03,
            y: top,
            width: 0.42,
            aspect: aspect,
            id: id,
          ),
        ]);
        _selected = id;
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

  /// 고른 사진을 뺀다.
  void _removePhoto() {
    final id = _selected;
    if (id == null) return;
    _remember();
    setState(() {
      _decor = _decor.withPhotos([
        for (final p in _decor.photos)
          if (p.id != id) p,
      ]);
      _selected = null;
    });
  }

  PhotoPlacement? _placed(String id) {
    for (final p in _decor.photos) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _movePhoto(PhotoPlacement next) {
    setState(
      () => _decor = _decor.withPhotos([
        for (final p in _decor.photos) p.id == next.id ? next : p,
      ]),
    );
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
      _decor = _decor.withStrokes([..._decor.strokes, live]);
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
      for (final s in _decor.strokes)
        if (!_touches(s, from, p, reach + s.size / 2)) s,
    ];
    if (kept.length != _decor.strokes.length) {
      setState(() => _decor = _decor.withStrokes(kept));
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
    if (ok) {
      ok = await widget.library.save(
        // 쪽 꾸밈 하나로 저장한다. 예전 글 쪽·그림 꾸밈은 이미 쪽 꾸밈으로 옮겨 왔다.
        record.copyWith(
          pageDecor: _decor,
          journal: const JournalLayout(),
          pictureDecor: const JournalLayout(),
          updatedAt: DateTime.now(),
        ),
      );
    }
    // 붙였다가 뺀 사진처럼 어느 기록에도 붙지 않은 새 사진을 치운다.
    if (ok) await widget.library.forgetFreshPhotos();
    if (!mounted) return;
    if (ok) {
      Analytics.pageEdited('decor');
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
    // 이번에 붙이고 저장하지 않은 사진은 이 기기에서 지운다.
    unawaited(widget.library.forgetFreshPhotos());
    Navigator.pop(context, false);
  }

  Widget _photoHandles(double width, PhotoPlacement p) {
    final id = p.id!;
    final active = _tool == _Tool.photo && _selected == id;
    return Positioned(
      left: p.x * width,
      top: p.y * width,
      width: p.width * width,
      height: p.height * width,
      child: IgnorePointer(
        ignoring: _tool != _Tool.photo,
        child: Transform.rotate(
          angle: p.rotation,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 사진을 끌어 옮긴다.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // 사진을 누르거나 끌면 그 사진을 고른다.
                  onTap: () => setState(() => _selected = id),
                  onPanStart: (_) {
                    _remember();
                    setState(() => _selected = id);
                  },
                  onPanUpdate: (d) {
                    final c = math.cos(p.rotation), s = math.sin(p.rotation);
                    final dx = (d.delta.dx * c - d.delta.dy * s) / width;
                    final dy = (d.delta.dx * s + d.delta.dy * c) / width;
                    final cur = _placed(id);
                    if (cur == null) return;
                    _movePhoto(
                      cur.copyWith(
                        x: (cur.x + dx).clamp(
                          -cur.width * 0.3,
                          1 - cur.width * 0.7,
                        ),
                        y: (cur.y + dy).clamp(0.0, 6.0),
                      ),
                    );
                  },
                  child: Semantics(
                    label: active ? '사진 옮기기' : '사진 고르기',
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
                      final cur = _placed(id);
                      if (cur == null) return;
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
                      final cur = _placed(id);
                      if (cur == null) return;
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
          OutlinedButton.icon(
            onPressed: _addPhoto,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
            label: const Text(JournalEditorScreen.addPhotoLabel),
          ),
          if (_selected != null)
            OutlinedButton.icon(
              onPressed: _removePhoto,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text(JournalEditorScreen.removePhotoLabel),
            ),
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

  /// 꾸밀 쪽: 다이어리와 같은 한 쪽 위에 손길을 받는 층을 얹는다.
  Widget _page() {
    final drawing = _tool != _Tool.photo;
    final record = _record;
    return DiaryPage(
      record: record,
      photos: _photos,
      showsOriginal: widget.library.journalShowsOriginal,
      decor: _loaded,
      liveStroke: _live,
      overlay: (width) {
        _pageWidth = width;
        _loaded ??= PageGeometry(width).decorFor(record);
        if (!drawing) {
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // 고른 사진의 손잡이가 다른 사진에 가리지 않게 맨 위에 둔다.
              for (final p in _decor.photos)
                if (p.id != null && p.id != _selected) _photoHandles(width, p),
              if (_selected case final id?)
                if (_placed(id) case final p?) _photoHandles(width, p),
            ],
          );
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) => _startStroke(d.localPosition, width),
          onPanUpdate: (d) => _extendStroke(d.localPosition, width),
          onPanEnd: (_) => _endStroke(),
          onPanCancel: _endStroke,
          child: const MouseRegion(
            cursor: SystemMouseCursors.precise,
            child: SizedBox.expand(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final drawing = _tool != _Tool.photo;
    // 다이어리와 같이 에이투지체로 쓴다.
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
                child: _page(),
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
