# oloid_showcase

Oloid 디자인 시스템을 한 웹 페이지에서 보는 Flutter Web 앱. 패키지의 `OloidGallery`를 그대로 띄우므로 이 앱에는 화면 코드를 따로 두지 않는다. 예제를 추가하려면 `../lib/src/gallery/gallery.dart`를 고친다.

```bash
flutter run -d chrome
flutter build web --release --no-web-resources-cdn   # build/web 을 정적 호스팅
```
