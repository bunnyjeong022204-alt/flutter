# Night Call (가칭)

매일 밤 걸려오는 전화를 받아 AI와 하루를 이야기하면, 그날이 십자수 한 칸으로 남는 회고형 챗봇이에요. Flutter 하나로 모바일과 웹을 함께 지원해요.

## 폴더

| 경로 | 내용 |
|---|---|
| `lib/` | Flutter 앱. 지금은 Phase 1(디자인 시스템)까지예요 |
| `assets/` | 글꼴, 종이 질감, 전화기 레이어 |
| `DESIGN_SYSTEM.md` | 색상·글꼴·질감·움직임·부품 정리 |
| `flutter_development_plan.md` | 전체 개발 계획 |
| `backend/` | Python AI 서버 (`backend/README.md`) |
| `night_call_github_handoff.zip` | 웹 미리보기(HTML)와 인계 문서 |

## Flutter 실행

이 저장소에는 `android/`, `ios/`, `web/` 같은 플랫폼 폴더가 아직 없어요. 처음 한 번만 만들어 주세요. 이미 있는 `lib/`와 `pubspec.yaml`은 덮어쓰지 않아요.

```
flutter create . --platforms=android,ios,web --project-name night_call
flutter pub get
flutter run -d chrome
```

Flutter 3.27 이상이 필요해요. 첫 화면에서 디자인 시스템 미리보기를 볼 수 있어요.
