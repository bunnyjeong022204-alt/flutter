# 일필로 (IL FILO)

기억을 한 획으로 시작해, 하루하루의 장면을 한 올의 실로 이어 모으는 기록 앱이에요.

**AI 공통 지침은 [`AI_GUIDE/README.md`](AI_GUIDE/README.md), 용어는 [`AI_GUIDE/PRODUCT_TERMS.md`](AI_GUIDE/PRODUCT_TERMS.md), 제품 기준은 [`diary_and_picture_book_prd.md`](diary_and_picture_book_prd.md) 예요.** 서로 다르면 용어 문서는 화면·데이터 이름을, PRD는 제품 요구사항을 따릅니다.

## 현재 구현 상태

| 기능 | 상태 |
|---|---|
| 오프닝 | 닫힌 정원 대문. 누르면 문이 열리며 대화창으로 들어가요. (전화기 인트로는 버렸어요) |
| 대화창: 텍스트 입력, 맥락 유지, 세션 구분 | 됨 |
| 음성 입력 | 웹은 지원 브라우저의 기기 내 인식, Android는 기기 내 인식 지원 시 사용해요. 인식된 글을 직접 확인하고 보내요 |
| AI 대화 | Render 서버에서 Gemini API 무료 등급을 사용해요. 서버 비밀 키가 필요하고, 무료 사용 한도에 닿으면 요청을 멈춰요 |
| 오늘의 페이지, 대표 장면 추출 | 됨 (서버의 무료 규칙으로 생성) |
| 실뜨기 그림 생성 | 됨. 털실을 감고 겹쳐 붙인 그림을 앱이 직접 그려요(아래) |
| 결과 수정, 그림 다시 만들기, 저장 | 됨 |
| 다이어리와 설정 | 날짜당 기록 하나를 보며, 다이어리 안에서 설정을 열어요 |
| 알림, 문체 선택, 내보내기 | 후속 단계 |

> 아래 임시 결정은 이전 가정의 기록이에요. 이후 사용자가 확정한 내용은 PRD와 공통 용어 문서가 우선합니다.

### PRD 17 미정 사항에 둔 임시 결정

- 그림: 이미지 생성 AI 대신 앱이 장면을 털실로 그림 (비용 없음, 화풍 통일)
- 글: 한 화면 분량, 따뜻한 문체 하나
- 입력: 텍스트 먼저
- 책: 하나의 책에 모든 기간, 날짜당 한 페이지 (다시 저장하면 바꿀지 확인)
- 수정 이력은 보관하지 않음. 글 보기 설정은 그림책 전체에 적용

### 데이터

저장한 기록과 사진은 기기에만 저장해요(`shared_preferences`, 웹은 브라우저 저장소). **암호화하지 않으며 계정·동기화가 없어요.** 대화 글과 선택된 관련 기록 일부는 Render 앱 서버를 거쳐 Google Gemini 무료 등급으로 가요. Google은 무료 등급 입력을 제품 개선에 사용할 수 있어요. 사진과 녹음 소리는 서버로 보내지 않아요. 무료 한도에 닿으면 요청을 멈추고, 결제 계정을 연결하지 않아요. Render 무료 서버는 잠들 수 있어 첫 요청이 다시 켜지는 데 약 1분 걸릴 수 있어요.

## 웹으로 실행하기

웹 로컬 개발은 `backend/README.md`를 따라 실행해요. 공개 서버 배포와 Android 빌드 흐름은 아래를 봐요.

```powershell
flutter build web --base-href /app/
```

```powershell
python backend/app.py
```

- http://127.0.0.1:8000/ : 앱 (닫힌 정원 대문으로 시작해요. `/app/`으로 열려요)

## 개발

Flutter 3.50 이상이 필요해요.

```powershell
flutter analyze
```

```powershell
flutter test
```

```powershell
python backend/tests/smoke_test.py
```

## Render 배포와 Android APK

1. 저장소를 Render에 연결하고 `render.yaml`의 무료 Web Service를 만들어요. Gemini API 키는 Render의 Environment에 `GEMINI_API_KEY` 비밀 값으로 등록해요. 키는 Flutter 앱이나 GitHub에 넣지 않아요.
2. Google AI Studio에서 무료 등급 API 키를 만들 때 Google Cloud Billing 계정을 연결하지 마세요. Google 무료 사용 한도에 닿으면 서버가 429를 받은 뒤 해당 실행 동안 Gemini 호출을 차단해요. 과금되지 않게 결제 계정을 연결하지 않는 설정이 함께 필요해요.
3. Render가 발급한 HTTPS 주소를 넣어 APK를 빌드해요:

```powershell
C:\Users\HK\flutter\bin\flutter.bat build apk --dart-define=API_BASE_URL=https://YOUR-SERVICE.onrender.com
```

Render 주소가 없거나 API 키를 설정하지 않으면 AI 대화는 연결되지 않아요. 첫 요청에는 무료 서버 기동으로 약 1분 걸릴 수 있어요. 현재 로컬 Android 개발은 `10.0.2.2:8000`을 사용하고, 기기 마이크 음성은 Android on-device recognizer와 한국어 언어 지원이 있어야 해요. iOS는 Mac/Xcode가 없어 이번 구현 범위에서 제외했어요.

웹 로컬 주소를 바꾸려면 `--dart-define=API_BASE_URL=http://127.0.0.1:8000`을 써요. 다른 웹 출처에서 열면 백엔드 `.env`의 `ALLOWED_ORIGINS`에도 그 출처를 적어요.

Android APK는 서버 주소를 빌드 변수로 받아요. 실제 Render 주소와 기기에서의 마이크 동작은 기기 테스트가 필요해요. iOS는 이번 범위에 포함되지 않아요.

## 그림의 기본 화풍

하루의 장면은 펼친 두 쪽(1200×800)에 걸친 한 장의 털실 그림이에요.

- **색감과 요소:** 바랜 빈티지 공예 장면. 분홍 절벽 위의 성, 굽은 오솔길, 침엽수와 자작나무, 늘어진 큰 나무, 토끼·사슴·파랑새, 장미와 뜨개 꽃
- **그림체:** 털실을 감고 겹쳐 붙인 작품. 소용돌이 하늘, 결을 따라 놓은 실, 돌돌 만 장미
- **구성:** 왼쪽 쪽은 먼 풍경(장소에 따라 성·마을·카페·바다 등), 오른쪽 쪽은 큰 나무 아래의 인물과 동물, 오른쪽 아래는 글 자리
- **만드는 법:** AI는 장소·날씨·사물 이름만 고르고, 그림은 `lib/features/stitch/`가 그려요. 장면과 번호(`seed`)가 같으면 늘 같은 그림이라 이미지 파일을 저장하지 않아요. 그리는 코드를 바꾸면 이미 저장한 그림도 함께 바뀌어요
- **확인:** `flutter test tool/render_scenes.dart` 로 예시 그림을 `build/scenes/`에 뽑아 볼 수 있어요
- 좁은 화면(폭 640 미만)에서는 글을 책 아래에 따로 보여 줘요

### 자수 화풍

페이지마다 **털실 / 자수**를 바꿀 수 있어요(그림 아래 단추). 장면과 글은 그대로이고 화풍만 바뀌어요.

- 자수는 같은 장면에서 모양이 있는 것(성, 나무, 인물 등)만 칸으로 나눠 X자 실로 채워요. 하늘·언덕 같은 바탕은 비워 둬요
- 색은 어두운 윤곽, 중간, 밝은 세 가지만 써요. 장면 번호마다 색 조합이 네 가지 중 하나로 정해져요(`lib/features/stitch/cross_stitch.dart`)
- 책의 글 보기 켜고 끄기도 페이지마다 따로예요

## 디자인 규칙

- 종이, 실, 천, 금속의 물성이 느껴지게. 색은 `lib/app/theme/colors.dart`
- 글꼴: **앱 전체가 에이투지체(A2Z)** 하나만 써요(느좋체는 2026-12-04에 뺐어요). 글꼴의 사용·재배포 조건은 확인이 필요해요
- 디자인 시스템(색·글꼴·간격·컴포넌트·접근성): [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md), 토큰: [`docs/design_tokens.json`](docs/design_tokens.json)
- 그림은 기본이 현실적인 일상 장면이고, 몽환적 연출은 다시 그리기에서 고를 때만 써요

## 폴더

| 위치 | 내용 |
|---|---|
| `lib/features/` | `garden` 정원 대문, `call` 정원 안 대화, `preview` 오늘의 페이지, `decorate` 다시 그리기 패널, `books` 두 권의 책, `stitch` 실뜨기 |
| `lib/models/`, `lib/services/` | 기록 모델, AI 연결, 저장, 효과음 |
| `assets/` | 대문·다이어리 사진, 아이콘, 종이 질감, 글꼴, 효과음 |
| `backend/` | Python 서버 |
| `docs/` | 이전 인수인계 문서, 참고 이미지, 시안 화면 |
| `tool/` | 효과음 생성 스크립트 |
