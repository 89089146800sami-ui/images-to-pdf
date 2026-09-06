# Фото в PDF

Android-приложение на Flutter: несколько изображений превращаются в один PDF локально на устройстве.

## Возможности

- Выбор нескольких изображений из системной галереи.
- Перестановка страниц перетаскиванием и удаление изображений.
- Одна картинка на страницу A4, автоматическая ориентация, без обрезки.
- Предпросмотр PDF, отправка через меню Android и сохранение через системный выбор папки.
- До 50 изображений; выбранные картинки уменьшаются до 2400 пикселей с качеством 90 для экономии памяти.
- Восстановление результата выбора, если Android завершил Activity во время работы галереи.
- Собственная иконка приложения с обозначением PDF вместо стандартной иконки Flutter.

## Разработка

Flutter 3.44.6 / Dart 3.12.2 и JDK 17. Установите Android SDK согласно требованиям Flutter.

В PowerShell задайте путь к Flutter SDK, если команда `flutter` не добавлена в PATH:

```powershell
$flutter = "C:\путь\к\flutter\bin\flutter.bat"
& $flutter pub get
& $flutter analyze
& $flutter test
& $flutter run
& $flutter build apk --debug --android-skip-build-dependency-validation
```

В обычном терминале, где Flutter добавлен в PATH, достаточно:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --debug
```

Готовый debug APK появится в `build/app/outputs/flutter-apk/app-debug.apk`. Он предназначен для тестирования. Перед публикацией настройте собственную release-подпись и окончательный applicationId.

## Код

- `lib/main.dart`: выбор изображений, список страниц, предпросмотр и сохранение.
- `lib/pdf_service.dart`: генерация PDF в отдельном isolate.
- `android/app/src/main/kotlin/com/devsandbox/image_to_pdf/MainActivity.kt`: Android Storage Access Framework для сохранения PDF без широкого доступа к хранилищу.
- `android/app/src/main/res/drawable/ic_pdf_launcher.xml`: векторная иконка приложения.
- `test/widget_test.dart`: проверка пустого списка, числа страниц и ошибки чтения.

Нет аккаунтов, паролей, токенов или серверной загрузки. Если пользователь выбирает облачное приложение в системном меню отправки/сохранения, передачей управляет выбранное приложение. Незавершённый список страниц не сохраняется после полного закрытия приложения. OCR, обрезка и сканирование камерой пока не реализованы.

## Зависимости

[image_picker](https://pub.dev/packages/image_picker/versions/1.1.2), [pdf](https://pub.dev/packages/pdf/versions/3.11.1), [printing](https://pub.dev/packages/printing/versions/5.13.4). Версии закреплены для установленного Flutter; `pubspec.lock` хранится в репозитории.
