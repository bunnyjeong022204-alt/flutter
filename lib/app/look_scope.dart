import 'package:material_ui/material_ui.dart';

import '../models/look.dart';
import '../services/library.dart';

/// 설정에서 고른 겉모습(대화창 배경, 캐릭터)을 화면 아래로 내려 준다.
/// 고르면 바로 다시 그린다. 위에 [LookScope] 가 없으면(시험 등) 처음 모습을 쓴다.
class LookScope extends InheritedNotifier<Library> {
  const LookScope({super.key, required Library library, required super.child})
    : super(notifier: library);

  static Library? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LookScope>()?.notifier;

  static ChatSky skyOf(BuildContext context) =>
      _of(context)?.chatSky ?? ChatSky.evening;

  static Companion companionOf(BuildContext context) =>
      _of(context)?.companion ?? Companion.girl;

  /// 설정에서 이 자리에 올린 사진. 없으면 고른 기본 모양을 쓴다.
  static LookImage? imageOf(BuildContext context, LookSlot slot) =>
      _of(context)?.lookImage(slot);
}
