# Облік калорій (Flutter + Firebase)

Курсова робота: застосунок для обліку спожитих калорій.

**Функціонал:** реєстрація / вхід / видалення акаунта (Firebase Auth), записи про їжу
(назва, ккал, тип прийому, дата й час) з редагуванням і видаленням, денна норма з
прогресом, історія по днях у вигляді списку та стовпчастої діаграми (7/14/30 днів),
унікальна іконка, нативний та анімований splash screen. Дані зберігаються у Cloud Firestore.

## Структура БД (Cloud Firestore)

```
users/{uid}                 name, email, dailyGoal (int), createdAt (timestamp)
users/{uid}/meals/{mealId}  name (string), calories (int), type (breakfast|lunch|dinner|snack), date (timestamp)
```
Зв'язок: один користувач (users) → багато записів (підколекція meals).

## Структура коду

```
lib/main.dart                       точка входу, ініціалізація Firebase
lib/theme.dart                      тема
lib/models/meal.dart                модель запису про їжу
lib/services/auth_service.dart      автентифікація, профіль, видалення акаунта
lib/services/meal_service.dart      CRUD записів у Firestore
lib/screens/splash_screen.dart      splash + AuthGate
lib/screens/login_screen.dart       вхід
lib/screens/register_screen.dart    реєстрація
lib/screens/home_screen.dart        нижня навігація (3 вкладки)
lib/screens/today_tab.dart          щоденник за день + прогрес
lib/screens/history_tab.dart        історія: графік (fl_chart) і список
lib/screens/profile_tab.dart        профіль, денна норма, вихід
lib/screens/add_edit_meal_screen.dart  створення / редагування запису
lib/screens/delete_account_screen.dart видалення акаунта
```

## Інструкція: запуск проєкту

Потрібно: Flutter SDK, Android Studio (плагіни Flutter і Dart), Node.js, обліковий запис Google.

### 1. Відкриття в Android Studio
1. Розпакуйте архів, наприклад у `C:\projects\calorie_tracker`.
2. Відкрийте термінал у цій папці та виконайте:
   ```
   flutter create . --org ua.edu.kursova --platforms=android
   flutter pub get
   dart run flutter_launcher_icons
   dart run flutter_native_splash:create
   ```
   (перша команда створює папку `android/`, вона не перезаписує `lib/`;
   дві останні генерують іконку та нативний splash із ваших зображень).
3. Android Studio → **File → Open** → виберіть папку `calorie_tracker`.
4. Дочекайтесь індексації. Якщо просить Flutter SDK: **File → Settings → Languages & Frameworks → Flutter** → шлях до SDK.
5. Створіть емулятор (**Device Manager → Create Device**, образ із Google Play) або підключіть телефон з USB-налагодженням.

### 2. Підключення Firebase
1. Відкрийте https://console.firebase.google.com → **Add project** (Analytics можна вимкнути).
2. **Build → Authentication → Get started → Sign-in method → Email/Password → Enable → Save.**
3. **Build → Firestore Database → Create database** → оберіть регіон (напр. `eur3`) → режим *Production*.
   Потім вкладка **Rules** — вставте та натисніть **Publish**:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
       match /users/{userId}/meals/{mealId} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
     }
   }
   ```
4. Встановіть інструменти (один раз):
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
   Якщо `flutterfire` не знайдено — додайте в PATH папку `%LOCALAPPDATA%\Pub\Cache\bin` (Windows) або `$HOME/.pub-cache/bin` (macOS/Linux) і перезапустіть термінал.
5. У папці проєкту виконайте `flutterfire configure`: оберіть свій Firebase-проєкт, платформу **android**.
   Команда створить `lib/firebase_options.dart` (замість заглушки) і `android/app/google-services.json`.
6. У Android Studio оберіть пристрій і натисніть **Run ▶**.

### Можливі проблеми
- `minSdkVersion ... cannot be smaller than 23` — у `android/app/build.gradle(.kts)` задайте `minSdk = 23`.
- `permission-denied` — не опубліковані правила Firestore (крок 2.3).
- `operation-not-allowed` — не ввімкнено Email/Password (крок 2.2).
- `Firebase не налаштовано` — не виконано `flutterfire configure`.
- Конфлікти версій пакетів — `flutter pub upgrade`. Версію `fl_chart` краще залишити `^0.69.0`.
