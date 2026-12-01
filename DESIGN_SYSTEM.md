# Night Call 디자인 시스템

실제 빈티지 물건을 화면에 놓은 것처럼 보이게 하는 것이 원칙이에요. 종이, 금속, 실, 인쇄물의 질감과 그림자를 쓰고, 평평한 디지털 UI는 최소화해요.

코드 위치는 `lib/app/theme/`(토큰)와 `lib/widgets/`(기본 부품)예요. `flutter run -d chrome`으로 실행하면 첫 화면에서 전부 볼 수 있어요(`lib/features/design_system/design_system_screen.dart`).

## 색상 — `colors.dart`

| 토큰 | 값 | 쓰임 |
|---|---|---|
| `paperMint` | `#DCE8E5` | 채팅 화면 배경 종이 |
| `lilac` | `#C5B7C0` | 인덱스 카드(통화 기록) |
| `rosePink` | `#E9BDD0` | 강조, 켜진 토글, 텍스트 선택 |
| `cherryBurgundy` | `#76283E` | 주요 버튼(끊기), 클립 |
| `chromeSilver` | `#C8C8C1` | 다이얼, 스터드 |
| `cocoaBrown` | `#594B45` | 본문·인쇄 잉크 |
| `inkBlack` | `#171514` | 전화기, 진한 글자 |
| `cream` | `#F5F0E5` | 입력창 종이 |
| `slipPaper` | `#F4F0E6` | 봇 메시지 쪽지 |
| `memoPaper` | `#F0DFE5` | 사용자 메시지 메모지 |
| `pureWhite` | `#FFFFFF` | 전화기 인트로 배경 |

## 글꼴 — `typography.dart`

| 어디에 | 글꼴 | 스타일 |
|---|---|---|
| 대화 채팅: 메시지 쪽지, 입력창, 대화 속 날짜 | **에이투지체** (`A2Z`, 100~900) | `chatBot`, `chatUser`, `chatInput`, `chatHint`, `chatDate` |
| 그 외 전부: 헤더, 타이머, 버튼, 안내 문구, 기록 카드 | **느좋체** (`Neujot`, 400·700) | `display`, `title`, `body`, `label`, `timer`, `callState`, `button`, `caption`, `toast` |

앱 기본 글꼴(ThemeData)은 느좋체이고, 채팅 위젯에서만 에이투지체 스타일을 명시해요. 다른 글꼴로 대체하지 않아요.

## 간격·모서리·그림자·기울기 — `spacing.dart`

- 간격: 4 / 8 / 12 / 16 / 24 / 32 / 48, 메시지 사이 17
- 모서리: 종이는 거의 각지게(2), 쪽지 8, 버튼 3. 둥근 건 다이얼·스피커 버튼뿐이에요.
- 그림자: 종이가 바닥에 놓인 느낌으로 넓고 흐린 그림자와 바로 아래 접촉 그림자 두 겹을 써요(`NCShadows.paper`, `lifted`).
- 기울기: 봇 쪽지 -0.35°, 사용자 쪽지 +0.55°, 입력창 -0.2°, 기록 카드 -1.2°. 완벽하게 정렬하지 않아요.

## 질감 — `textures.dart`

- `NCPaper` (mint / slip / memo / lilac / cream): 바탕색에 종이 사진 질감을 섞은 `BoxDecoration`
- `NCPaperBackground`: 화면 전체 종이 배경과 섬유 노이즈
- `NCPaperGrain`: 절차적 종이 섬유·먼지 (같은 크기면 항상 같은 무늬)
- `NCStitchFabric`: 십자수 원단 격자
- `NCAssets`: 텍스처·전화기 레이어 경로

## 움직임 — `motion.dart`

- 원칙: 스티커처럼 기울며 붙기 / 다이얼처럼 감기는 반동 / 클립처럼 "딸깍" 고정
- 시간: sticker 180ms, clip 220ms, stitch 280ms, dial 420ms, screen 580ms, 수화기 들기 760ms
- `NCPhoneRig`: 전화기 레이어 계산(웹 미리보기와 같은 값)
  - `handset(pick, ringT:)`: 0 = 받침 위(+42°, (400, 34) 이동), 1 = 들린 상태(원본 사진). 들어 올릴 때 70px 호를 그려요.
  - `cord(handset)`: 바닥점은 고정하고, 코드 윗부분을 수화기 연결부까지 늘려요.
  - `ring(t)`: 띠링·띠링 두 번 → 1.6초 쉼, 14Hz 떨림

## 기본 부품 — `lib/widgets/`

| 위젯 | 설명 |
|---|---|
| `NCPaperSlip` | 메시지 쪽지(봇 / 사용자) |
| `NCPaperCard` | 일반 종이 카드 |
| `NCIndexCard` | 탭 3개가 솟은 라일락 인덱스 카드 |
| `NCLabel` | 대문자 라벨 |
| `NCStitchIcon` | 십자수 아이콘 10종, `progress`로 한 땀씩 채우기 |
| `NCStitchPainter` | 임의 패턴을 수놓는 페인터(십자수 달력에서 재사용) |
| `NCStudText` | 은색 스터드 글자(확정 순간에만 사용) |
| `NCPrimaryButton` | 버건디 버튼(끊기) |
| `NCRoundToggle` | 둥근 토글(스피커) |
| `NCDialSendButton` | 다이얼 멈춤쇠 모양 전송 버튼 |
| `NCPhoneLayers` | 실사 전화기 3레이어(정지 장면). Phase 3에서 애니메이션으로 구동해요 |

## 에셋

| 경로 | 내용 |
|---|---|
| `assets/fonts/neujot/` | 느좋체 Regular, Bold |
| `assets/fonts/a2z/` | 에이투지체 9가지 굵기 |
| `assets/textures/` | 민트·미색 종이 질감 |
| `assets/phone/` | 전화기 몸체·수화기·코드 레이어(1260×1010, 배경 투명) |
