import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'services/ai_service.dart';
import 'services/library.dart';
import 'services/look_images.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    NightCallApp(aiService: HttpAiService(), library: await openLibrary()),
  );
}

/// 기기에 저장할 수 없는 환경이어도 앱은 열리고, 그 사실을 알려 준다.
Future<Library> openLibrary() async {
  try {
    return Library(await PrefsStore.open(), lookImages: openLookImages());
  } catch (e) {
    debugPrint('저장소를 열지 못했어요: $e');
    return Library(MemoryStore(), persistent: false);
  }
}
