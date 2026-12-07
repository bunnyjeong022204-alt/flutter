import 'dart:async';
import 'dart:typed_data';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:json_schema_builder/json_schema_builder.dart'
    hide ValidationResult;
import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import 'photo_mood.dart';

/// 꾸미기 패널이 쓸 수 있는 A2UI 컴포넌트의 전부.
///
/// 패널 정의(JSON)는 이 목록에 있는 이름만 그릴 수 있다. 목록에 없는 이름은 아무것도 그리지 않고,
/// 함수는 하나도 등록하지 않아 정의가 코드를 실행하거나 주소를 열 수 없다.
/// 사진과 미리보기처럼 앱만 가진 상태는 [DecorHost] 가 건넨다.
abstract final class DecorCatalog {
  static const id = 'https://night-call.invalid/a2ui/decor_catalog_v1.json';

  static final CatalogApi _basic = BasicCatalog.v0_9();

  static CatalogImplementation build() => CatalogImplementation(
    id: id,
    components: [panel, row, choice, text, photo, preview, button],
    themeSchema: _basic.themeSchema,
    definitions: _basic.definitions,
  );

  /// 제목과 차례로 놓인 항목들.
  static final panel = ComponentImplementation(
    name: 'DecorPanel',
    schema: Schema.object(
      properties: {
        'title': CommonSchemas.dynamicString,
        'children': CommonSchemas.childList,
      },
      required: ['children'],
    ),
    builder: (context, node, props, buildChild) {
      final title = props.string('title');
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Semantics(
              header: true,
              child: Text(title, style: NCBookText.title),
            ),
          for (final child in props.children('children'))
            Padding(
              key: NodeKey(child.instanceId),
              padding: const EdgeInsets.only(top: 14),
              child: buildChild(child),
            ),
        ],
      );
    },
  );

  /// 단추를 가로로 놓는다.
  static final row = ComponentImplementation(
    name: 'DecorRow',
    schema: Schema.object(
      properties: {'children': CommonSchemas.childList},
      required: ['children'],
    ),
    builder: (context, node, props, buildChild) => Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final child in props.children('children'))
          KeyedSubtree(
            key: NodeKey(child.instanceId),
            child: buildChild(child),
          ),
      ],
    ),
  );

  /// 선택 단추 묶음. `multiple` 이 아니면 하나만 고르고, `optional` 이면 다시 눌러 지울 수 있다.
  static final choice = ComponentImplementation(
    name: 'DecorChoice',
    schema: Schema.object(
      properties: {
        'label': CommonSchemas.dynamicString,
        'hint': CommonSchemas.dynamicString,
        'options': Schema.list(
          items: Schema.object(
            properties: {
              'value': Schema.string(),
              'label': Schema.string(),
              // 색 조합이면 글자 대신 이 색들(#RRGGBB)을 칩으로 보여 준다. label 은 화면 읽기용이다.
              'colors': Schema.list(items: Schema.string()),
            },
            required: ['value', 'label'],
          ),
        ),
        'value': CommonSchemas.dynamicStringList,
        // '기본' 단추로 되돌릴 값. 없으면 아무것도 고르지 않은 상태다.
        'defaultValue': Schema.list(items: Schema.string()),
        'multiple': Schema.boolean(),
        'optional': Schema.boolean(),
      },
      required: ['label', 'options', 'value'],
    ),
    builder: (context, node, props, buildChild) {
      final selected = props.list('value').whereType<String>().toList();
      final multiple = props.boolean('multiple') ?? false;
      final optional = props.boolean('optional') ?? false;
      final write = props.writable('value');
      final label = props.string('label') ?? '';
      final hint = props.string('hint');
      final defaults = props.list('defaultValue').whereType<String>().toList();
      final isDefault =
          selected.length == defaults.length &&
          selected.toSet().containsAll(defaults);
      void reset() {
        try {
          write?.set(defaults);
        } on A2uiDataError {
          // 쓸 수 없는 곳에 묶였으면 그대로 둔다.
        }
      }

      void toggle(String value) {
        final on = selected.contains(value);
        final List<String> next;
        if (multiple) {
          next = on
              ? [
                  for (final v in selected)
                    if (v != value) v,
                ]
              : [...selected, value];
        } else {
          if (on && !optional) return;
          next = on ? const [] : [value];
        }
        try {
          write?.set(next);
        } on A2uiDataError {
          // 패널 정의가 쓸 수 없는 곳에 묶였으면 고르지 않은 채로 둔다.
        }
      }

      return _Field(
        label: label,
        hint: hint,
        onReset: write == null || isDefault ? null : reset,
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final Object? item in props.list('options'))
              if (item case {
                'value': final String value,
                'label': final String text,
              })
                if (item['colors'] case final List colors
                    when colors.isNotEmpty)
                  PaletteChip(
                    label: text,
                    colors: [
                      for (final c in colors.whereType<String>())
                        Color(
                          0xFF000000 | int.parse(c.substring(1), radix: 16),
                        ),
                    ],
                    selected: selected.contains(value),
                    onTap: write == null ? null : () => toggle(value),
                  )
                else
                  _Pill(
                    text: text,
                    selected: selected.contains(value),
                    onTap: write == null ? null : () => toggle(value),
                  ),
          ],
        ),
      );
    },
  );

  /// 한 줄 글 입력. 데이터 모델에 바로 쓴다.
  static final text = ComponentImplementation(
    name: 'DecorText',
    schema: Schema.object(
      properties: {
        'label': CommonSchemas.dynamicString,
        'hint': CommonSchemas.dynamicString,
        'placeholder': CommonSchemas.dynamicString,
        'value': CommonSchemas.dynamicString,
        'maxLength': Schema.integer(),
        // '기본' 단추로 되돌릴 글. 없으면 빈칸이다.
        'defaultValue': Schema.string(),
        // 맨 위에 눈에 띄게 둘 칸이면 true.
        'emphasis': Schema.boolean(),
      },
      required: ['label', 'value'],
    ),
    builder: (context, node, props, buildChild) => _Field(
      label: props.string('label') ?? '',
      hint: props.string('hint'),
      emphasis: props.boolean('emphasis') ?? false,
      onReset:
          props.writable('value') == null ||
              (props.string('value') ?? '') ==
                  (props.string('defaultValue') ?? '')
          ? null
          : () => props
                .writable('value')!
                .set(props.string('defaultValue') ?? ''),
      child: _BoundTextField(
        value: props.string('value') ?? '',
        placeholder: props.string('placeholder'),
        label: props.string('label') ?? '',
        maxLength: (props.number('maxLength') ?? 200).toInt(),
        onChanged: props.writable('value')?.set,
      ),
    ),
  );

  /// 사진 한 장 자리.
  static final photo = ComponentImplementation(
    name: 'DecorPhoto',
    schema: Schema.object(
      properties: {
        'label': CommonSchemas.dynamicString,
        'hint': CommonSchemas.dynamicString,
      },
      required: ['label'],
    ),
    builder: (context, node, props, buildChild) => _Field(
      label: props.string('label') ?? '',
      hint: props.string('hint'),
      child: _PhotoSlot(host: DecorHost.of(context)),
    ),
  );

  /// 새 그림 미리보기.
  static final preview = ComponentImplementation(
    name: 'DecorPreview',
    schema: Schema.object(properties: {'label': CommonSchemas.dynamicString}),
    builder: (context, node, props, buildChild) => _Field(
      label: props.string('label') ?? '',
      child: _Preview(host: DecorHost.of(context)),
    ),
  );

  /// 그리기·적용·취소 단추. 누르면 `action` 의 이벤트를 패널 밖으로 보낸다.
  /// 눌러도 되는지는 앱이 정한다([DecorHost.canRun]).
  static final button = ComponentImplementation(
    name: 'DecorButton',
    schema: Schema.object(
      properties: {
        'label': CommonSchemas.dynamicString,
        // draw / apply / cancel. 단추를 켤지 정할 때 쓴다.
        'kind': Schema.string(),
        'primary': Schema.boolean(),
        'action': CommonSchemas.action,
      },
      required: ['label', 'kind', 'action'],
    ),
    builder: (context, node, props, buildChild) {
      final host = DecorHost.of(context);
      final action = props.action('action');
      final enabled = action != null && host.canRun(props.string('kind') ?? '');
      final label = props.string('label') ?? '';
      final onPressed = enabled ? () => unawaited(action()) : null;
      return props.boolean('primary') ?? false
          ? FilledButton(onPressed: onPressed, child: Text(label))
          : OutlinedButton(onPressed: onPressed, child: Text(label));
    },
  );
}

/// 앱이 가진 상태(사진 한 장, 새 그림)를 패널의 컴포넌트에 건넨다.
class DecorHost extends InheritedWidget {
  const DecorHost({
    super.key,
    required this.photo,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.photoNotice,
    required this.preview,
    required this.canRun,
    required super.child,
  });

  final DecorPhoto? photo;
  final VoidCallback onAddPhoto;
  final VoidCallback onRemovePhoto;

  /// 사진 자리 아래에 잠깐 보이는 안내. 없으면 null.
  final String? photoNotice;
  final DecorPreviewState preview;

  /// 이 이름의 동작 단추를 지금 눌러도 되는지.
  final bool Function(String action) canRun;

  static DecorHost of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DecorHost>()!;

  @override
  bool updateShouldNotify(DecorHost old) =>
      photo != old.photo ||
      photoNotice != old.photoNotice ||
      preview != old.preview ||
      canRun != old.canRun;
}

/// 고른 사진. 이 기기 안에서만 쓰고 서버로 보내지 않는다.
class DecorPhoto {
  const DecorPhoto({required this.name, required this.bytes, this.mood});

  final String name;
  final Uint8List bytes;

  /// 사진에서 읽은 색감과 밝기. 읽지 못했으면 null 이고 그림에 반영하지 않는다.
  final PhotoMood? mood;
}

/// 미리보기 자리의 상태.
sealed class DecorPreviewState {
  const DecorPreviewState();
}

class PreviewEmpty extends DecorPreviewState {
  const PreviewEmpty();
}

class PreviewDrawing extends DecorPreviewState {
  const PreviewDrawing();
}

class PreviewReady extends DecorPreviewState {
  const PreviewReady({
    required this.scene,
    required this.seed,
    required this.style,
  });

  final SceneSpec scene;
  final int seed;
  final PictureStyle style;
}

class PreviewFailed extends DecorPreviewState {
  const PreviewFailed(this.message);

  final String message;
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    this.hint,
    this.emphasis = false,
    this.onReset,
    required this.child,
  });

  static const resetLabel = '기본';

  final String label;
  final String? hint;

  /// 이 칸을 기본값으로 되돌린다. 이미 기본값이면 null 이라 '기본' 단추가 흐리게 보인다.
  final VoidCallback? onReset;

  /// 강조하는 칸은 테두리 있는 바탕 위에 조금 큰 제목으로 놓는다.
  final bool emphasis;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: (emphasis ? NCBookText.title : NCBookText.body)
                      .copyWith(
                        fontWeight: FontWeight.w700,
                        color: emphasis ? NCColors.cherryBurgundy : null,
                      ),
                ),
              ),
              // 이 칸만 기본값으로 되돌린다(2026-12-07 사용자 요청).
              Semantics(
                button: true,
                label: '$label $resetLabel값으로 되돌리기',
                excludeSemantics: true,
                child: TextButton.icon(
                  key: ValueKey('reset-$label'),
                  onPressed: onReset,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    visualDensity: VisualDensity.compact,
                    foregroundColor: NCColors.cherryBurgundy,
                    textStyle: DefaultTextStyle.of(context).style
                        .copyWith(fontSize: 13),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: const Text(resetLabel),
                ),
              ),
            ],
          ),
        if (hint != null) Text(hint!, style: NCBookText.small),
        const SizedBox(height: 6),
        child,
      ],
    );
    if (!emphasis) return column;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: NCColors.userPaper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NCColors.cherryBurgundy, width: 1.4),
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: column),
    );
  }
}

/// 색 조합 하나: 겹친 동그라미 다섯 개를 테두리 둥근 칸에 담는다(Figma il-flio 43:74~43:106 프레임).
/// 프레임(880×368, 동그라미 250, 간격 125, 검은 1px 테두리, 배경 없음)을 같은 비율로 줄인다.
/// 왼쪽 색이 위에 겹친다. Figma 에 고른 상태 모양은 따로 없어, 고르면 테두리만 앱의 강조색으로 굵게 한다.
class PaletteChip extends StatelessWidget {
  const PaletteChip({
    super.key,
    required this.label,
    required this.colors,
    required this.selected,
    this.onTap,
  });

  /// 칩의 높이. 너비는 프레임 비율(880:368)을 따른다.
  static const height = 46.0;
  static const _scale = height / 368;

  final String label;
  final List<Color> colors;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const width = 880 * _scale;
    const dot = 250 * _scale;
    const step = 125 * _scale;
    final n = colors.length;
    final first = width / 2 - step * (n - 1) / 2 - dot / 2;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: '색 조합 $label',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? NCColors.cherryBurgundy : const Color(0xFF000000),
            width: selected ? 2.4 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                // 오른쪽부터 그려 왼쪽 색이 위에 온다.
                for (var i = n - 1; i >= 0; i--)
                  Positioned(
                    left: first + step * i,
                    top: (height - dot) / 2,
                    width: dot,
                    height: dot,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors[i],
                        shape: BoxShape.circle,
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
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.selected, this.onTap});

  final String text;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: text,
      excludeSemantics: true,
      child: Material(
        color: selected ? NCColors.userPaper : NCColors.cream,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? NCColors.cherryBurgundy : NCColors.botEdge,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                text,
                style: NCBookText.small.copyWith(
                  color: selected ? NCColors.cherryBurgundy : NCColors.botInk,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BoundTextField extends StatefulWidget {
  const _BoundTextField({
    required this.value,
    required this.label,
    required this.maxLength,
    this.placeholder,
    this.onChanged,
  });

  final String value;
  final String label;
  final String? placeholder;
  final int maxLength;
  final void Function(Object? value)? onChanged;

  @override
  State<_BoundTextField> createState() => _BoundTextFieldState();
}

class _BoundTextFieldState extends State<_BoundTextField> {
  late final TextEditingController _text = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(_BoundTextField old) {
    super.didUpdateWidget(old);
    if (widget.value != _text.text) _text.text = widget.value;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LimitedBox(
      maxWidth: 480,
      child: TextField(
        controller: _text,
        enabled: widget.onChanged != null,
        maxLength: widget.maxLength,
        minLines: 1,
        maxLines: 3,
        style: NCBookText.body,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: widget.placeholder,
          semanticCounterText: '',
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({required this.host});

  static const addLabel = '사진 고르기';
  static const removeLabel = '사진 빼기';

  final DecorHost host;

  @override
  Widget build(BuildContext context) {
    final photo = host.photo;
    final notice = host.photoNotice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (photo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.memory(
                  photo.bytes,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  semanticLabel: '고른 사진 ${photo.name}',
                  errorBuilder: (_, _, _) => const SizedBox.square(
                    dimension: 64,
                    child: Icon(Icons.image_not_supported_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  // 한 장이 있어도 누를 수 있다. 누르면 막고 안내한다.
                  OutlinedButton.icon(
                    onPressed: host.onAddPhoto,
                    icon: const Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 18,
                    ),
                    label: const Text(addLabel),
                  ),
                  if (photo != null)
                    TextButton.icon(
                      onPressed: host.onRemovePhoto,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text(removeLabel),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(
                notice,
                style: NCBookText.small.copyWith(color: NCColors.danger),
              ),
            ),
          ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.host});

  final DecorHost host;

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (host.preview) {
      PreviewEmpty() => const Text(
        '고른 조건으로 그리면 여기에 새 그림이 보여요. 지금 그림은 적용하기 전까지 그대로예요.',
        style: NCBookText.small,
      ),
      PreviewDrawing() => const Row(
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text('새 그림을 수놓는 중…', style: NCBookText.small),
        ],
      ),
      PreviewFailed(:final message) => Text(
        '$message 지금 그림은 그대로예요.',
        style: NCBookText.small.copyWith(color: NCColors.danger),
      ),
      PreviewReady(:final scene, :final seed, :final style) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PictureSpread(
            scene: scene,
            seed: seed,
            style: style,
            label: '새 ${style.label} 그림 미리보기',
          ),
          // 그리지 못한 요청은 조용히 버리지 않고 알린다(2026-12-07 사용자 요청).
          if (scene.unmet.isNotEmpty)
            Padding(
              key: const ValueKey('preview-unmet'),
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                wishUnmetText(scene.unmet),
                style: NCBookText.small.copyWith(
                  color: NCColors.cherryBurgundy,
                ),
              ),
            ),
        ],
      ),
    };
    return Semantics(liveRegion: true, child: body);
  }
}
