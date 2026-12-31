# Oloid

> 올로이드는 두 원을 직각으로 엇갈려 감싼 입체다. 굴러가는 동안 표면의 모든 점이
> 한 번씩 바닥에 닿고, 무게중심은 거의 흔들리지 않는다.
>
> 이 패키지도 그렇게 쓰이길 바란다. 앱마다 굴러가는 방향(브랜드 색, 기능)은 달라도
> 모두 같은 바닥(토큰과 원칙)을 딛고, 중심(조용한 캔버스, 의미 있는 색, 본문이
> 주인공)은 흔들리지 않는다.

LuceForge 앱 공용 Flutter 디자인 시스템. memoaid의 색상·타이포·radius·간격 토큰과 반복 UI 패턴(시트, 리스트 row, 메타데이터 chip, AI 카드, 하단 플로팅 바, 토스트)을 패키지로 묶었다.

- 디자인 의도와 원칙의 원본: `memoaid/Design.md`
- 이 패키지는 그 의도를 코드로 옮긴 구현이다. 토큰 값을 바꿀 때는 Design.md와 함께 바꾼다.

| 라이트 | 다크 |
| --- | --- |
| ![light](test/goldens/gallery_light.png) | ![dark](test/goldens/gallery_dark.png) |

## 1. 앱에 추가하기

### 배포용: git 의존성 (권장)

앱의 `pubspec.yaml`:

```yaml
dependencies:
  oloid:
    git:
      url: https://github.com/qqwert1122/oloid.git
      ref: v0.10.0   # 태그로 고정한다. main을 쓰면 빌드마다 결과가 달라질 수 있다.
```

Xcode Cloud와 GitHub Actions는 앱 저장소만 clone하므로 `path:` 의존성으로는 CI 빌드가 깨진다. CI에서 받을 수 있게 반드시 git 의존성으로 둔다.

> 저장소를 private으로 두면 CI가 이 저장소를 clone할 권한이 따로 필요하다.
> 공개 저장소가 가장 단순하다(토큰과 위젯만 있고 비밀 값은 없다).

### 로컬 개발: pubspec_overrides.yaml

디자인 시스템을 고치면서 앱에서 바로 보고 싶을 때는 앱 루트에 `pubspec_overrides.yaml`을 만든다.

```yaml
dependency_overrides:
  oloid:
    path: ../oloid
```

그리고 앱의 `.gitignore`에 `pubspec_overrides.yaml`을 추가한다. 로컬에서는 path를, CI에서는 git 태그를 쓰게 된다.

## 2. 테마 연결

```dart
import 'package:oloid/oloid.dart';

MaterialApp(
  theme: OloidTheme.light(),
  darkTheme: OloidTheme.dark(),
  themeMode: ThemeMode.system, // 앱 설정값을 넘겨도 된다
  home: const HomePage(),
);
```

이것만으로 Pretendard 폰트, Material 3, 배경색, 하단 네비게이션, 진행 표시, 버튼, 입력창 스타일이 적용된다. **폰트 파일을 앱에 따로 넣을 필요가 없다**(패키지에 번들됨).

### 앱마다 브랜드 색 바꾸기

구조(배경·텍스트·간격)는 공유하고 주 액션 색만 바꾼다.

```dart
theme: OloidTheme.light(primary: const Color(0xFF00A86B)),
darkTheme: OloidTheme.dark(primary: const Color(0xFF00A86B)),
```

토큰을 더 바꾸려면:

```dart
theme: OloidTheme.fromColors(
  OloidColors.light().copyWith(todo: Colors.teal),
  Brightness.light,
),
```

## 3. 토큰 쓰기

```dart
final c = context.oloid;            // 현재 테마(라이트/다크)의 OloidColors

Text('제목', style: OloidTypography.title.copyWith(color: c.textPrimary));
Text('3분 전', style: OloidTypography.caption.copyWith(color: c.primary));

Container(
  padding: const EdgeInsets.all(OloidSpacing.row),
  decoration: BoxDecoration(
    color: c.surface,
    borderRadius: BorderRadius.circular(OloidRadius.card),
  ),
);
```

| 그룹 | 클래스 | 값 |
| --- | --- | --- |
| 색 | `OloidColors` (`context.oloid`) | primary, background, backgroundSecondary, surface, textPrimary, textSecondary, border, shadow, divider · 의미색 person, location, date, favorite, danger, todo, positive, warning · AI 전용 aiGradient*, aiBorder, aiInset |
| 글자 | `OloidTypography` | largeTitle 34, title 28, subTitle 22, headline 17, body 15, bodyStrong 15/600, input 16, caption 13, captionStrong 13/600, tab 16, button 15 · `textTheme`(Material 역할 매핑) · 자간은 모두 0 |
| radius | `OloidRadius` | xs 4, chip 6, control 8, card 12, button 16, sheet 20, pill 24, dialog 32 |
| 간격 | `OloidSpacing` | s1 4 … s8 32, screen 16, row 16, sheet 24, indent 24, pageTitle, chip |
| 아이콘 | `OloidIconSize` | metadata 12, row 16, nav 24, picker 24 |
| 모션 | `OloidMotion` | fast 250ms, standard 300ms, shimmer 1800ms, number 1000ms, toast 2s |
| 그림자 | `OloidShadows` | floating(colors), dialog |

## 4. 컴포넌트

| 컴포넌트 | 언제 쓰나 |
| --- | --- |
| `OloidPageTitle('기록')` | 홈·탭 등 최상위 화면 제목. 뒤로가기 없이 표시 |
| `OloidSubpageHeader(title:, onBack:)` | 설정 등 하위 화면 헤더. 회색 뒤로가기 아이콘과 왼쪽 정렬 제목 |
| `OloidPinnedAppBar(title:)` | 스크롤 후에도 남는 fade형 헤더 |
| `OloidListRow(child:, onTap:)` | 기록성 콘텐츠. 카드 대신 row + 얇은 구분선 |
| `OloidChip.tag('카페')` / `.person('민지')` / `.location('성수동')` / `OloidChip(label:, color:)` | 메타데이터 |
| `OloidPanel(child:)` | stat card 같은 독립된 정보 덩어리 |
| `OloidSectionHeader('알림')`, `OloidSettingRow(icon:, title:, subtitle:, trailing:, onTap:, padding:)` | 설정 화면. 스위치 줄은 `trailing: Switch.adaptive(...)`, 패널 안에서는 `padding`의 좌우를 0으로 |
| `OloidAppInfoSection(onReview:, onContact:, onTerms:, onPrivacy:, onAnalyticsChanged:)` | 설정 화면마다 들어가는 항목 묶음. 콜백을 준 항목만 나오고 버전은 늘 나온다. 문구는 `labels`로 바꾼다 |
| `OloidVersionRow()` | 설치된 앱의 실제 버전. 코드에 버전을 적지 않는다 |
| `OloidButton(label:, onPressed:, variant:, icon:, dense:)` | primary / tonal(옅은 브랜드색, 보조 액션) / secondary / destructive. `dense`는 패널 안 40px 높이 |
| `OloidConfirmSheet.show(...)` → `bool?` | 삭제·수정 전 확인. 기본으로 아래로 당겨 닫기 지원 |
| `OloidInfoSheet.show(...)` | 안내 + 확인 버튼. 기본으로 아래로 당겨 닫기 지원 |
| `showOloidBottomSheet(context, title:, actions:, builder:, heightFactor: 0.7)` | 작성·편집·상세 sheet. 손잡이 아래 상단 바(왼쪽 닫기, 가운데 제목, 오른쪽 액션)가 기본. 당길 때 원형 진행 표시가 나오며 `enableDrag: false`로 당겨 닫기를 끈다. 상단 바가 필요 없으면 `showTopBar: false` |
| `OloidSheetTopBar(title:, actions:)`, `OloidSheetButton(icon:, tooltip:, onPressed:)` | 상세·편집 sheet 상단 바와 그 안의 42px 회색 원형 버튼. sheet를 직접 그릴 때 쓴다. `tooltip`은 화면 읽기가 읽는 버튼 이름이기도 하다 |
| `OloidPullDownDismissSheetBody(child:, onDismiss:)` | 직접 만든 sheet 본문에 진행 표시가 있는 당겨 닫기를 붙인다 |
| `OloidAiSparkleIcon(size:, color:, animated:)` | memoaid의 네 꼭짓점 AI 별 심볼. 벡터로 그리며 크기·색·애니메이션을 조절한다 |
| `OloidFloatingBar(placeholder:, onTap:)` | 하단 입력/검색 진입점. `Positioned(left: 0, right: 0, bottom: 0)` 안에 둔다 |
| `OloidAiCard(child:)`, `OloidAiDecoration.card/inset(context)` | AI 보조 surface 전용 |
| `OloidAiAnswerCard(child:, iconSize:, animated:)` | memoaid 검색 답변처럼 AI 별 헤더와 본문을 담는 카드 |
| `OloidAiBubble(label:, onTap:)` | memoaid 검색 제안어처럼 우측에 쌓아 보여주는 둥근 질문 말풍선 |
| `OloidGradientBackground(gradient:, shape:, child:)`, `OloidGradient` | 인스타그램·선셋·캔디·오션·오로라 메쉬 그라데이션 배경. 화면 배경으로 쓸 때는 투명한 `Scaffold`를 `child`로 넣는다. `BoxShape.circle`은 고르는 화면의 견본 |
| `OloidUnderlineTabBar(labels:, controller:)` | 화면 안의 내용을 나누는 밑줄 탭 |
| `OloidAppleLoginButton`, `OloidGoogleLoginButton`, `OloidGoogleLogo` | 로그인 버튼. 로그인 창을 여는 동안 `isLoading: true` |
| `showOloidMoreSheet(context, builder:)` | 회색 액션·스위치·메타데이터를 담는 더 보기 시트 |
| `OloidMoreAction(title:, icon:, trailing:, onTap:)`, `OloidMoreSwitch(title:, value:, onChanged:)` | 회색 배경의 액션·스위치 행. 화면 읽기에서 각각 버튼·스위치로 읽힌다 |
| `OloidMorePanel(child:)`, `OloidMetadataCard(items:, footer:)` | 보조 정보 패널·아이콘/라벨/값 메타데이터 |
| `OloidCalendarPicker.show(context, showTimePicker:, rangeSelectionEnabled:)` | MemoAid 날짜·시간 피커. 두 날짜를 고르는 기간 모드 지원 |
| `OloidDropdownMenu<T>(trigger:, items:, value:, onChanged:)` | MemoAid 스타일 드롭다운. 선택 배경·아이콘·너비·위치·비활성 지원 |
| `OloidDropdownTrigger(label:)` | 설정의 언어·테마 선택에 쓰는 34px 트리거 |
| `OloidProfileCard(title:, avatar:, subtitle:, badges:, action:, footer:)` | 설정·계정 화면 프로필 카드. 앱별 아바타·provider badge·액션을 끼워 넣는다 |
| `OloidPhotoViewer.show(context, photos:, initialIndex:)` | 전체 화면 사진 보기. 핀치 확대, 여러 장 넘기기, 아래로 당겨 닫기 |
| `OloidShimmerBorder(isActive:, child:)` | 홈 간단입력 등 포커스된 입력창의 강조 테두리 |
| `OloidToast.success/error/warning/info(context, '저장했어요')` | 짧은 상태 메시지. SnackBar 대신 |
| `OloidEmptyState(message:)` | 빈 상태 |
| `OloidGallery()` | 카탈로그. 디버그 메뉴에 붙여 현재 테마로 확인 |

### 페이지 헤더

홈·탭처럼 뒤로 갈 화면이 없는 곳은 `OloidPageTitle`을 쓴다. 설정이나 상세 화면처럼 이전 화면으로 돌아가는 하위 페이지에는 MemoAid 설정과 같은 `OloidSubpageHeader`를 둔다. 뒤로가기 아이콘은 `textSecondary`, 제목은 왼쪽 정렬 `title`(28px/700)이며, 본문 상단의 행이라 스크롤 콘텐츠 안에 넣으면 함께 스크롤된다. 뒤로가기 동작은 `onBack`으로 전달한다.

```dart
SliverToBoxAdapter(
  child: OloidSubpageHeader(
    title: '맥락 목록',
    backTooltip: '뒤로',
    onBack: () => Navigator.of(context).maybePop(),
  ),
)
```

### 더 보기 시트

MemoAid처럼 손잡이·닫기 버튼·중앙 제목 아래에 회색 콘텐츠 블록을 배치한다. 본문은 높이에 맞춰 스크롤되고, 최상단에서 당기면 닫기 진행 표시가 나온다. `builder`에는 스크롤을 제외한 콘텐츠를 전달한다.

```dart
var hidden = false;
await showOloidMoreSheet<void>(
  context,
  builder: (sheetContext) => StatefulBuilder(
    builder: (context, setSheetState) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        OloidMoreAction(
          title: '공유하기',
          icon: Icons.ios_share_rounded,
          onTap: share,
        ),
        const SizedBox(height: 8),
        OloidMoreSwitch(
          title: '추천에서 제외하기',
          value: hidden,
          onChanged: (value) => setSheetState(() => hidden = value),
        ),
        const SizedBox(height: 24),
        const OloidMetadataCard(items: [
          OloidMetadataItem(
            icon: Icons.schedule_rounded, label: '작성일', value: '2026. 12. 03',
          ),
        ]),
      ],
    ),
  ),
);
```

액션과 스위치 행은 `surface` 배경·radius 24를 사용하고, 메타데이터와 일반 패널은 radius 16·안쪽 여백 16이다. 액션에는 `description`, `trailing`, `destructive`, `enabled`를 지정할 수 있다. 탭하면 자동으로 닫지 않으므로 필요할 때 호출부에서 `Navigator.pop`한다.

스위치는 앱이 `value`를 갱신하는 방식이다. 저장 중이거나 조작할 수 없을 때는 `onChanged: null`로 비활성화한다. 비동기 저장·오류 안내는 앱에서 처리한다. `OloidMorePanel`에는 여러 `OloidSettingRow`나 임의 위젯을 넣어 하나의 회색 배경으로 묶을 수도 있다.

메타데이터 항목은 `icon` 없이도 표시할 수 있고, 긴 값은 기본으로 줄바꿈한다. `maxLines`를 지정하면 말줄임하며 `footer`에는 추가 안내나 위젯을 넣는다. 모든 색상은 현재 Oloid 테마를 따른다.

### 캘린더·시간·기간 피커

MemoAid의 둥근 캘린더 패널과 원형 선택 날짜를 공유한다. `showTimePicker: true`면 시간 줄과 점선 시간 추가 버튼을 표시하고, `false`면 날짜만 고른다. 날짜와 시간은 확인 버튼을 눌러 확정하며 취소하면 `null`을 반환한다.

```dart
final selection = await OloidCalendarPicker.show(
  context,
  initialDate: DateTime.now(),
  showTimePicker: true,
);
// selection?.start: 선택 날짜, selection?.startTime: 선택 시간(없으면 null)
```

`rangeSelectionEnabled: true`면 첫 탭이 시작일, 두 번째 탭이 종료일이 된다. 역순으로 고르면 날짜를 정렬하고, 같은 날 두 번은 하루짜리 기간으로 처리한다. 시작·종료일은 단일 선택과 같은 원형이고 중간 날짜는 primary 20% 배경으로 연결한다. 세 번째 탭은 새 기간을 시작한다. 두 날짜를 모두 고르기 전에는 확인할 수 없다.

```dart
final period = await OloidCalendarPicker.show(
  context,
  rangeSelectionEnabled: true,
  showTimePicker: false,
  initialRange: DateTimeRange(
    start: DateTime(2026, 11, 10),
    end: DateTime(2026, 11, 15),
  ),
);
// period?.start / period?.end: 양 끝 날짜(종료일 포함)
```

기간 모드에서 시간을 켜면 시작·종료 시간을 각각 추가·수정·제거할 수 있다. 같은 날 종료 시간이 시작 시간보다 이르면 확인을 막는다. `OloidCalendarSelection`은 날짜와 선택적 시간을 분리해서 반환하며 `startDateTime`·`endDateTime`으로 합친 값도 읽을 수 있다. 시간이 없는 날짜는 자정으로 합친다.

`firstDay`·`lastDay`로 선택 가능 범위를 정한다. 기본은 2020년부터 내년 말까지다. `initialDate`와 `initialRange`는 함께 지정하지 않는다. `OloidCalendarPicker(onConfirmed:, onClose:)`를 직접 배치할 수도 있다. 월·요일과 기본 버튼 문구는 앱의 Material 로케일을 따르고, 시간 안내는 `noTimeLabel`·`addTimeLabel`·`removeTimeLabel`로 번역을 전달한다.

### 드롭다운

`OloidDropdownMenu`는 MemoAid 공용 드롭다운과 같은 radius 16, 얇은 테두리, 은은한 그림자와 선택 항목 배경을 쓴다. 선택 여부에 관계없이 글자 위치가 같고, 라이트·다크 색상은 현재 Oloid 테마를 따른다. 항목은 40px, 기본 메뉴 너비는 132px다. `width`, `offset`, `itemHeight`, `borderColor`, `selectedItemColor`, `boxShadow`로 조절할 수 있다.

```dart
OloidDropdownMenu<ThemeMode>(
  value: themeMode,
  trigger: const OloidDropdownTrigger(label: '테마'),
  items: const [
    OloidDropdownMenuItem(value: ThemeMode.system, label: '시스템'),
    OloidDropdownMenuItem(value: ThemeMode.light, label: '라이트'),
    OloidDropdownMenuItem(value: ThemeMode.dark, label: '다크'),
  ],
  onChanged: updateThemeMode,
)
```

`trigger`에는 앱의 임의 위젯도 쓸 수 있다. `enabled: false` 또는 `onChanged: null`이면 열리지 않는다. 항목의 `icon`은 `IconData`를 받는다.

### 프로필 카드

`OloidProfileCard`는 MemoAid 설정의 프로필 카드 외곽과 행 간격, 점선 비회원 안내, 하단 구분선을 공유한다. 계정 모델·아바타 로딩·provider 표시는 앱에서 전달한다. `borderOnly: true`는 설정 상단처럼 배경 없이 테두리만 표시하고, `footer`에는 요금제나 사용량 같은 요약 행을 넣는다.

```dart
OloidProfileCard(
  title: '홍길동',
  avatar: const CircleAvatar(radius: 23, child: Icon(Icons.person)),
  subtitle: 'user@example.com',
  badges: [const Icon(Icons.apple, size: 18)],
  borderOnly: true,
  onTap: openAccount,
)
```

```dart
final ok = await OloidConfirmSheet.show(
  context,
  title: '기록을 삭제할까요?',
  content: '삭제한 기록은 되돌릴 수 없어요.',
  confirmText: '삭제',
  destructive: true,
);
if (ok == true) OloidToast.success(context, '삭제했어요');
```

`OloidToast`는 앱 쪽 wrapper(`ToastificationWrapper` 등)가 필요 없다.

### 바텀시트 상단 바

상세·편집 sheet는 memoaid와 같은 상단 바를 쓴다. 손잡이 아래 좌우 16px·위아래 8px 여백에 왼쪽 원형 닫기 버튼, 가운데 제목(headline 17/600), 오른쪽 원형 액션 버튼(수정·저장·더보기)을 둔다. 버튼은 42px 회색(`backgroundSecondary`) 원이고 아이콘은 라이트에서 검정, 다크에서 textPrimary다. 제목은 오른쪽 버튼 수와 상관없이 sheet 가운데에 온다. 확인·안내 sheet는 이 상단 바 없이 왼쪽 정렬 제목을 쓴다.

```dart
showOloidBottomSheet<void>(
  context,
  title: '태그 이름 수정',
  actions: [
    OloidSheetButton(icon: Icons.check_rounded, tooltip: '저장', onPressed: save),
  ],
  builder: (context) => const EditForm(),
);
```

AI 별 심볼은 크기와 색을 지정하거나 은은하게 움직이게 할 수 있다.

```dart
const OloidAiSparkleIcon(size: 20, animated: true);
const OloidAiSparkleIcon(size: 20, color: Colors.indigo);

OloidAiBubble(label: '작년에 자주 간 카페는 어디였지?', onTap: search);

OloidAiAnswerCard(
  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
  child: Text('성수동의 카페를 자주 기록했어요.'),
);
```

### 바텀시트 당겨 닫기

Oloid 시트는 모두 기본으로 당겨 닫기를 제공한다. 시작한 곳에 따라 두 가지로 움직인다.

- **본문을 당기면** memoaid처럼 시트는 그대로 있고 본문이 손가락을 따라 내려온다. 아래쪽 중앙의 원형 표시가 진행률만큼 차고, 임계값(72px)에 닿으면 중간 세기 햅틱이 울린다. 넘겨서 놓으면 닫히고, 손을 되돌리면 진행률도 줄어 닫히지 않는다.
- **손잡이나 상단 바를 끌면** 시트가 손가락을 따라 내려오고 뒤 배경이 함께 밝아진다. 진행 표시는 없다. 충분히 내리거나 빠르게 튕기면 닫힌다.

시스템이 터치를 취소하면(전화, 알림 센터 등) 임계값을 넘었더라도 닫지 않는다. `enableDrag: false`로 이 동작을 끄고, 바깥 영역 탭 닫기는 `isDismissible: false`로 따로 끌 수 있다.

```dart
showOloidBottomSheet<void>(
  context,
  enableDrag: true,
  builder: (context) => const EditForm(),
);
```

직접 만든 시트에는 `OloidPullDownDismissSheetBody`를 씌운다. 스크롤 본문은 저절로 따라 내려오고, 스크롤이 없는 본문은 움직일 부분을 `OloidSheetBodyFollower`로 감싼다.

```dart
OloidPullDownDismissSheetBody(
  child: ListView(
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    children: [...],
  ),
)
```

### 네이티브 리퀴드 글래스 (iOS 26 이상)

| 컴포넌트 | 언제 쓰나 |
| --- | --- |
| `OloidGlassButton(sfSymbol:, icon:, semanticLabel:, onPressed:)`, `OloidGlassBackButton()` | 헤더의 원형 버튼. `prominent: true`면 브랜드 색, `title`을 주면 캡슐 버튼 |
| `OloidGlassSegmentedControl(segments:, selectedIndex:, onChanged:)` | 두세 가지 보기 전환 |
| `OloidGlassTabBar(items:, selectedIndex:, onTabSelected:, onAddPressed:)` | 떠 있는 하단 탭 바. `onAddPressed`를 주면 원형 추가 버튼이 붙는다. `Scaffold(extendBody: true)`와 함께 쓴다 |
| `OloidGlassPillTabBar(items:, selectedIndex:, onTabSelected:, visible:)` | memoaid의 하단 바. 배경 없이 선택한 탭 뒤에만 알약이 있다. 스크롤할 때 `visible`을 꺼서 숨긴다. 본문 위에 `OloidBottomFade`를 깔고, 떠 있는 입력창은 `OloidAboveBottomBar`로 감싼다 |
| `OloidGlassInput(controller:, leading:, trailing:, maxLines:)`, `OloidInputAction` | 떠 있는 입력창. 두 줄이 되면 입력칸이 넓어지고 버튼이 아래로 내려간다 |
| `OloidGlassSurface(radius:, onPressed:, child:)` | 임의의 Flutter 콘텐츠 아래에 까는 유리 면 |

앱에서 두 곳을 연결해야 한다.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OloidGlass.ensureInitialized();
  runApp(const MyApp());
}

MaterialApp(navigatorObservers: [OloidGlass.observer]);
```

`ensureInitialized`를 부르지 않았거나 iOS 25 이하·다른 플랫폼이면 비치지 않는 Flutter 면으로 그린다. `observer`는 시트나 대화상자가 화면을 덮는 동안 뒤 화면의 유리를 Flutter 그림으로 바꿔, 네이티브 뷰가 하얗게 뜨는 문제를 막는다. 흐림으로 유리를 흉내 내지 않는다.

### 사진 확대와 닫기

사진을 누르면 검은 전체 화면 뷰어를 연다. 사진은 두 손가락으로 확대·축소하고, 확대된 상태에서는 드래그해 이동한다. 여러 장은 좌우로 넘긴다. 확대하지 않은 상태에서 아래로 충분히 당기거나 빠르게 당기면 닫히며, 당기는 동안 사진은 작아지고 배경과 상단 컨트롤은 사라져 뒤 화면이 드러난다.

```dart
await OloidPhotoViewer.show(
  context,
  photos: [
    Image.file(File(imagePath), fit: BoxFit.contain),
    Image.network(remoteImageUrl, fit: BoxFit.contain),
  ],
  initialIndex: 0,
);
```

각 항목에는 `Image.file`, `Image.network` 등 화면에 맞는 사진 위젯을 전달한다. 이미지 로딩·오류 표현은 전달한 위젯에서 처리한다. 한 장만 전달하면 장수 표시를 숨긴다.

### 간단입력 포커스 shimmer

홈 간단입력 창은 포커스됐을 때만 primary 색 테두리에 배경색 하이라이트가 천천히 지나간다. 같은 테두리를 빠른 할 일 입력창에도 쓸 수 있다. 포커스를 잃으면 애니메이션과 테두리가 사라지고, 기기의 애니메이션 감소 설정에서는 정적인 primary 테두리를 보여준다.

```dart
AnimatedBuilder(
  animation: focusNode,
  builder: (context, child) => OloidShimmerBorder(
    isActive: focusNode.hasFocus,
    borderRadius: OloidRadius.card,
    child: child!,
  ),
  child: inputCard,
)
```

기본 테두리는 `context.oloid.primary`와 흰색 하이라이트를 사용하며, 기본 굵기는 1.25px, 반복 주기는 `OloidMotion.shimmer`(1.8초)다. `OloidGallery`의 '입력 포커스 shimmer'에서 켜고 끄며 확인할 수 있다.

## 5. 기존 앱 옮기기

이미 `AppColors`/`AppTextStyles`가 있는 앱(memoaid, 100-timer, assetorbit 등)은 한 번에 갈아엎지 않고 다음 순서로 옮긴다.

1. pubspec에 의존성 추가, `MaterialApp`의 theme을 `OloidTheme`로 교체.
2. 기존 `AppColors`의 getter가 `OloidColors`를 가리키게 바꿔 호출부는 그대로 둔다. 전역 dark 플래그 대신 `context.oloid`를 쓰는 게 목표다.
3. 화면을 고칠 때마다 `AppColors.x` → `context.oloid.x`, `AppTextStyles.x` → `OloidTypography.x`, 공용 시트·토스트를 `Ds*` 컴포넌트로 바꾼다.
4. 다 옮기면 앱의 `assets/fonts/Pretendard-*`와 pubspec `fonts:` 항목을 지운다.

| memoaid | oloid |
| --- | --- |
| `AppColors.primaryColor` | `context.oloid.primary` |
| `AppColors.background` / `backgroundSecondary` / `surface` | `context.oloid.background` / `backgroundSecondary` / `surface` |
| `AppColors.textPrimary` / `textSecondary` / `border` / `shadow` | `context.oloid.textPrimary` / … |
| `AppTextStyles.body` 등 | `OloidTypography.body` 등 |
| `AiCardStyle.decoration()` / `insetDecoration()` | `OloidAiDecoration.card(context)` / `inset(context)` |
| `ConfirmBottomSheet.show(confirmColor: Colors.redAccent)` | `OloidConfirmSheet.show(destructive: true)` |
| `InfoBottomSheet.show(contents:)` | `OloidInfoSheet.show(bullets:)` |
| `AppToast.success` | `OloidToast.success` |
| `DragHandle`, `PinnedAppBar` | `OloidDragHandle`, `OloidPinnedAppBar` |

`fontFamily: 'Pretendard'`로 직접 지정한 곳은 앱 폰트를 지우기 전에 `OloidTypography.fontFamily`로 바꿔야 한다.

## 6. 디자인 시스템 고치기

```bash
flutter analyze
flutter test --exclude-tags golden
flutter test --tags golden --update-goldens   # 모양을 바꿨다면 카탈로그 스크린샷 갱신
```

### 웹에서 디자인 한눈에 보기 (Flutter Web 쇼케이스)

`example/`은 `OloidGallery`를 그대로 띄우는 Flutter Web 앱이다. 화면을 따로 그리지 않으므로 컴포넌트나 갤러리를 고치면 웹 페이지에도 바로 반영된다. 새 컴포넌트를 만들면 `lib/src/gallery/gallery.dart`에만 예제를 추가한다.

- 넓은 창: 라이트·다크 휴대폰 프레임을 나란히 보여주고, 상단에서 브랜드 색을 바꿔 볼 수 있다. 시트·토스트·사진 뷰어는 각 프레임 안에서 열린다.
- 좁은 창(모바일 브라우저): 갤러리 하나를 전체 화면으로 띄우고 우측 상단 버튼으로 라이트·다크를 전환한다.

```bash
cd example && flutter run -d chrome
```

`main`에 push하면 `.github/workflows/pages.yml`이 이 앱을 빌드해 GitHub Pages(https://qqwert1122.github.io/oloid/)에 배포한다. 처음 한 번은 저장소 Settings → Pages → Source를 "GitHub Actions"로 바꿔야 한다.

직접 빌드해 다른 웹 서버에 올릴 수도 있다. GitHub Pages처럼 하위 경로에 올릴 때는 `--base-href "/oloid/"`를 덧붙인다.

```bash
cd example && flutter build web --release --no-web-resources-cdn
```

### 일반 웹(HTML/CSS)에서 쓰기

Flutter가 아닌 웹 페이지용으로 `css/`에 같은 디자인을 HTML/CSS로 옮겨 두었다. 문서와 예제는 https://qqwert1122.github.io/oloid/css/ 에서 본다.

- `css/oloid-tokens.css`: 색·간격·radius·타이포그래피 CSS 변수와 Pretendard `@font-face`. **직접 고치지 않는다.** `test/web_tokens_test.dart`가 Dart 토큰에서 만들고, 값이 어긋나면 테스트가 실패한다.
- `css/oloid.css`: 컴포넌트 스타일. 클래스 이름은 위젯 이름을 따른다(`OloidButton` → `.oloid-button`). 위젯 모양을 바꾸면 여기도 함께 바꾼다.
- `css/oloid.js`: 시트(`<dialog>`), 드롭다운, 토스트 동작. 의존성 없음.
- `css/index.html`: 문서 페이지. 예제 HTML 코드는 데모 마크업에서 자동으로 보여주므로 데모만 고치면 된다.

```html
<link rel="stylesheet" href="css/oloid.css">  <!-- oloid-tokens.css와 ../fonts/를 함께 둔다 -->
<script src="css/oloid.js" defer></script>
<body class="oloid">
```

토큰을 바꾼 뒤에는 CSS 변수도 갱신한다.

```bash
flutter test --update-goldens test/web_tokens_test.dart
```

캘린더 피커, 사진 뷰어, 당겨 닫기 진행 표시는 아직 Flutter에만 있다.

릴리스는 `pubspec.yaml`의 version과 `CHANGELOG.md`를 올리고 같은 이름의 태그(`v0.2.0`)를 push한다. 각 앱은 `ref`를 새 태그로 바꾼 뒤 `flutter pub upgrade oloid`을 실행한다. 토큰 이름을 바꾸거나 지우는 변경은 minor 버전을 올리고 CHANGELOG에 옮기는 방법을 적는다.

## 원칙 요약

- 캔버스는 조용하게: 카드보다 row, 그림자는 떠 있는 것에만.
- 색은 의미가 있을 때만: 주 액션·선택·메타데이터 타입·상태.
- 메타데이터는 작게: chip, 아이콘, 낮은 투명도.
- AI gradient는 AI 보조 surface에만.
- 짧은 메시지는 `OloidToast`, 확인은 `OloidConfirmSheet`, 편집은 bottom sheet.
- 문구는 `~해요` 톤.
