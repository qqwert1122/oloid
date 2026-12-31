## 0.10.1

* 유리 효과를 쓰지 못하는 기기에서 `OloidGlassTabBar`의 추가 버튼 `+`가 왼쪽 위로 치우치던 문제를 고쳤다.

## 0.10.0

* `OloidAppInfoSection`: 설정 화면마다 들어가는 사용 통계, 별점, 문의하기, 이용약관, 개인정보처리방침, 버전 묶음.
* `OloidVersionRow`: 설치된 앱의 실제 버전을 보여 주는 줄. `pubspec.yaml`의 버전을 올리면 함께 바뀐다.
* `package_info_plus`를 의존성에 추가했다.

## 0.9.0

**추가**

* `OloidGradientBackground`, `OloidGradient`: 책탑의 메쉬 그라데이션 배경 다섯 가지.
* `OloidUnderlineTabBar`: 책탑의 밑줄 탭.
* `OloidGlassInput`, `OloidInputAction`: 두 줄이 되면 넓어지는 리퀴드 글래스 입력창. memoaid 홈 입력창의 동작이다.
* `OloidGlassPillTabBar`, `OloidBottomFade`, `OloidAboveBottomBar`: memoaid의 하단 바. iOS 26에서는 알약이 유리로 바뀌며 옮겨 간다.
* `OloidAppleLoginButton`, `OloidGoogleLoginButton`, `OloidGoogleLogo`.
* 갤러리에 위 컴포넌트를 함께 보는 화면을 넣었다.

## 0.8.2

* 키보드가 올라오면 `heightFactor`를 준 시트가 화면 맨 위까지 커져 상단 바가 Dynamic Island에 가리던 문제를 고쳤다. 시트는 상태 바 아래에서 멈춘다.
* 시트가 닫힌 뒤 `OloidGlassTabBar`와 `OloidGlassSurface`가 잠깐 비어 보이던 문제를 고쳤다. 네이티브 뷰가 그려질 때까지 Flutter로 그린 모습을 남겨 둔다.

## 0.8.1

* 스크롤이 없는 짧은 시트 본문(확인 시트 등)도 당기면 스크롤 본문과 같은 저항으로 손가락을 따라 내려온다. 0.8.0에서는 진행 표시만 움직였다.

## 0.8.0

**바꿔야 하는 것**

* 아이콘 인자가 `IconData`에서 Font Awesome의 `FaIconData`로 바뀌었다. `FontAwesomeIcons.x`를 그대로 넘긴다.
* `OloidTypography`의 스타일이 `const`가 아니라 getter다. 앱이 `OloidTypography.fontFamily`를 바꿔 글씨체를 고를 수 있다. 이 스타일을 쓰는 자리의 `const`를 지운다.
* Dart 3.9 이상이 필요하고, iOS 네이티브 코드가 있는 플러그인이 됐다.

**당겨 닫기**

* 본문 당겨 닫기를 memoaid 방식으로 맞췄다.
* 손잡이와 상단 바를 끌면 시트가 따라 내려오고 배경이 밝아진다. 책탑에서 쓰던 동작이다.
* 시스템이 터치를 취소하면 닫지 않는다.

**추가**

* 네이티브 리퀴드 글래스: `OloidGlass`, `OloidGlassButton`, `OloidGlassBackButton`, `OloidGlassSegmentedControl`, `OloidGlassTabBar`, `OloidGlassSurface`. 마이델로지와 having moments에서 쓰던 구현을 합쳤다.
* `OloidPill`, `OloidColors.secondary`/`onPrimary`/`onSecondary`, AI 별 색 `aiIconStart`/`aiIconEnd`, `OloidAiBubble(gradient:)`, `OloidProfileCard(borderRadius:)`.
* `example/`에 iOS 앱을 추가했다.

**화면 읽기**

* 당겨 닫기 제스처를 화면 읽기(VoiceOver·TalkBack) 정보에서 뺐다. 전에는 스크롤이 없는 sheet 본문이 스크롤 액션이 붙은 한 항목으로 합쳐졌다. `showOloidBottomSheet`에 글과 입력창을 넣으면 제목·안내문이 입력창 이름으로 이어 읽혔고, `OloidConfirmSheet`의 제목과 본문도 한 덩어리로 읽혔다. 이제 항목마다 따로 읽힌다. 닫기는 닫기 버튼이나 바깥 영역으로 한다.
* `OloidSheetButton`이 `tooltip`을 화면 읽기용 버튼 이름으로 알린다. 전에는 이름이 tooltip으로만 전달돼, `onPressed`가 null인 버튼(예: 아직 저장할 수 없는 저장 버튼)이 iOS VoiceOver에서 아예 잡히지 않았다. 이제 누를 수 없는 버튼으로 읽힌다. 길게 눌러 보는 tooltip과 `find.byTooltip`은 그대로다.
* `onTap`이 있는 `OloidMoreAction`이 일반 글이 아니라 버튼으로 읽히고, `enabled: false`면 누를 수 없는 버튼으로 읽힌다. `OloidMoreSwitch`는 전처럼 스위치로 읽힌다.
* `OloidCalendarPicker`의 닫기·확인 버튼도 `OloidSheetButton`처럼 이름을 화면 읽기에 알린다. 전에는 날짜를 다 고르기 전의 확인 버튼이 iOS VoiceOver에서 잡히지 않았다. 이름은 전처럼 Material 로케일의 닫기·확인 문구다.
* 위 변경은 모두 화면 읽기 정보만 바꾼다. 모양과 터치 동작은 그대로다. 앱에서 같은 문제를 피하려고 이 위젯들을 `Semantics`로 감쌌다면 지워도 된다.

## 0.7.1

* 일반 웹용 HTML/CSS 버전을 `css/`에 추가했다. CSS 변수(`oloid-tokens.css`)는 Dart 토큰에서 자동 생성하고 테스트로 동기화를 확인한다. 컴포넌트 CSS·동작 스크립트·문서 페이지를 함께 두고 GitHub Pages의 `/css/`에 배포한다.
* `example/`에 Flutter Web 쇼케이스 앱을 추가했다. `OloidGallery`를 라이트·다크 휴대폰 프레임에 나란히 띄우고 브랜드 색을 바꿔 볼 수 있다.
* 갤러리 맨 아래에 `OloidSubpageHeader`, `OloidProfileCard`, `OloidAiAnswerCard`, `OloidAiBubble`, `OloidAiSparkleIcon` 예제를 추가했다. 골든이 찍는 상단 영역 밖이라 스냅샷은 그대로다.
* `OloidPinnedAppBar`의 기본 제목 색을 `textSecondary`에서 `textPrimary`로 바꿨다(CSS의 `.oloid-pinned-app-bar__title`도 같이). 옅은 회색 제목은 배경 대비가 1.9:1이라 잘 읽히지 않았다.
* MemoAid 스타일의 `showOloidMoreSheet`, `OloidMoreAction`, `OloidMoreSwitch`, `OloidMorePanel`, `OloidMetadataCard`를 추가했다. 회색 배경 안에 액션·스위치·아이콘·메타데이터를 조합하며, 시트는 진행 표시가 있는 당겨 닫기를 제공한다.

## 0.7.0

* `OloidCalendarPicker`와 `OloidCalendarSelection`을 추가했다. 선택적 시간 피커, 두 번 탭하는 기간 선택, 원형 시작·종료일과 연한 기간 배경을 제공한다. 기간의 시작·종료 시간도 각각 설정할 수 있다.

* MemoAid 스타일의 `OloidDropdownMenu<T>`, `OloidDropdownMenuItem<T>`, `OloidDropdownTrigger`를 추가했다. 둥근 메뉴, 선택 항목 배경, 아이콘, 비활성 상태와 라이트·다크 테마를 지원한다.
* `dropdown_button2`와 `table_calendar`를 의존성에 추가했다.
* 갤러리에 드롭다운 예제를 추가하고 라이트·다크 스냅샷을 현재 렌더링에 맞춰 갱신했다.

## 0.6.0

* 바텀시트 닫기 진행률을 MemoAid와 같은 스크롤 당김 거리로 계산하도록 수정했다. 손을 되돌리면 진행률도 줄고, 임계값에 도달한 채 놓을 때만 닫힌다. 일반 본문은 수직 드래그만 처리한다.
* `OloidSubpageHeader`를 추가했다. MemoAid 설정처럼 회색 뒤로가기 아이콘과 왼쪽 정렬 제목을 표시하며, 최상위 화면의 `OloidPageTitle`과 구분한다.
* `OloidProfileCard`를 추가했다. 설정 프로필 카드의 기본 레이아웃, 비회원 점선 안내, 선택 가능한 하단 요약 영역을 제공하며, 계정별 위젯은 앱에서 전달한다.

## 0.5.0

* 바텀시트를 아래로 당길 때 닫기 진행 표시를 추가했다. 작성·편집, 확인, 안내 sheet가 진행률 원형 표시와 임계 도달 햅틱을 사용한다.
* `OloidAiSparkleIcon` 벡터 심볼과 memoaid 검색 스타일의 `OloidAiBubble`, `OloidAiAnswerCard`를 추가했다.
* `OloidIconSize.nav`를 18px에서 24px로 조정했다.

## 0.4.0

* `showOloidBottomSheet`가 memoaid 상세·편집 sheet와 같은 상단 바를 기본으로 그린다: 왼쪽 원형 닫기, 가운데 제목(`title`), 오른쪽 원형 액션(`actions`). 끄려면 `showTopBar: false`. 기존 호출도 이제 닫기 버튼이 생긴다.
* `OloidSheetTopBar`, `OloidSheetButton`(42px 회색 원, 라이트 검정·다크 textPrimary 아이콘)을 추가했다.

## 0.3.2

* `OloidShimmerBorder`가 활성 여부와 상관없이 같은 위젯 트리를 유지한다. 전에는 포커스로 켜지는 순간 감싼 child가 다시 만들어져 TextField의 입력 연결과 입력 중인 글자가 사라졌다. 이제 비활성일 때는 테두리만 그리지 않는다.

## 0.3.1

* `BottomSheetThemeData`에서 지원하지 않는 `enableDrag` 인자를 제거해 앱 빌드 오류를 수정했다. 당겨 닫기 설정은 각 시트의 `showModalBottomSheet` 호출에서 유지한다.

## 0.3.0

* `OloidPhotoViewer`를 추가했다. 핀치 확대·이동, 사진 넘기기, 드래그에 반응하는 전체 화면 닫기를 제공하고 갤러리에서 동작을 확인할 수 있다.
* `OloidShimmerBorder`와 `OloidMotion.shimmer`를 추가했다. 입력 포커스 강조에 쓰며, 애니메이션 감소 설정에서는 정적인 테두리로 표시한다.
* Oloid 바텀시트에 당겨 닫기 동작을 명시적으로 적용하고 `enableDrag` 옵션을 통일했다. 바깥 영역 탭 닫기는 `isDismissible`로 별도 제어한다.

## 0.2.1

* caption과 captionStrong을 12px에서 13px로 키웠다(memoaid 앱 코드와 같은 값). `Design.md`와 웹 토큰은 아직 12px이다.

## 0.2.0

* `OloidButton`에 `icon`, `dense`, `tonal` 변형을 추가했다. secondary 글자색을 textPrimary 70%로 바꿔 비활성 버튼과 구분되게 했다.
* `OloidSettingRow`에 `padding`, `iconColor`를 추가했다.
* `OloidTheme`이 Filled·Outlined·Segmented 버튼(radius 16), Card(surface, radius 12), Dialog(radius 32), PopupMenu(radius 8) 모양을 정한다.
* caption을 `Design.md`·웹과 같은 12px(line height 1.4)로 맞췄다. memoaid 앱 코드는 13px라 옮길 때 1px 작아진다.
* 모든 텍스트 토큰의 letterSpacing을 0으로 고정하고, `bodyStrong`·`captionStrong`·`textTheme`을 추가했다. `OloidTheme`이 이 textTheme을 쓴다.
* `OloidTheme`의 bottomSheetTheme이 배경을 투명으로 두지 않고 기본 sheet 모양(background, 상단 radius 20)을 준다.
* `OloidTheme`이 ColorScheme의 surface·surfaceContainer*·onSurface·outlineVariant·secondaryContainer를 중립 토큰에 묶는다. 브랜드 색이 면에 비치지 않는다.

## 0.1.0

* 패키지 이름을 `oloid`로, 클래스 접두어를 `Oloid`로 정했다(예: `OloidTheme`, `OloidColors`, `context.oloid`).

* memoaid 기준 첫 릴리스: 색상·타이포·radius·간격·모션 토큰, `OloidTheme` 라이트/다크, Pretendard 번들.
* 컴포넌트: `OloidButton`, `OloidConfirmSheet`, `OloidInfoSheet`, `showOloidBottomSheet`, `OloidDragHandle`, `OloidListRow`, `OloidChip`, `OloidPanel`, `OloidSectionHeader`, `OloidSettingRow`, `OloidEmptyState`, `OloidPageTitle`, `OloidPinnedAppBar`, `OloidFloatingBar`, `OloidAiCard`, `OloidToast`, `OloidGallery`.
