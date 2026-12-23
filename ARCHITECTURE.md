# Architecture

Flutter app (Android and iOS targets). All data is local; there is no network layer.

Attached media is copied into the app's documents folder (`data/media.dart`); state stores only file names. Device plugins (pickers, recorder, players) sit behind `screens/chat/devices.dart` so tests can fake them.

```
lib/
  main.dart, app.dart   bootstrap, theme mode, signed-in switch
  theme/                colour tokens (TgColors ThemeExtension) and ThemeData
  data/                 models, seed data, AppStore (state + simulation + persistence)
  widgets/              shared components and formatters
  screens/<area>/       auth, home, chat, search, compose, contacts, calls, settings, profile
test/unit/              behaviour tests
test/golden/            screen renders, written to screenshots/
```

- **State:** one `AppStore` (`ChangeNotifier`) exposed by `StoreScope` (`InheritedNotifier`). Screens read `context.store` and change state only through store methods.
- **Persistence:** the whole state is one JSON value in `shared_preferences`. Unreadable state is set aside under `tg.state.v1.unreadable` and the sample data is loaded. This will not scale to large histories; move to a database before that matters.
- **Navigation:** imperative `Navigator` with `push()`; bottom tabs in `screens/home`.
- **Simulation:** delivery ticks, typing and replies run on timers (`AppStore.simulate`). Tests turn this off and inject a clock.
- **Backend boundary:** a real integration would replace `AppStore`'s internals (e.g. TDLib behind the same methods). Nothing talks to Telegram today.
