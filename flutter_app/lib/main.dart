import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/config/api_config.dart';
import 'core/theme/bundled_fonts.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/design_tokens.dart';
import 'core/router/app_router.dart';
import 'core/l10n/app_localizations.dart';
import 'providers/locale_provider.dart';
import 'services/api/api_http.dart';

void main() async {
  checkReleaseApiConfig();
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: MirrorColors.bg,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  runApp(AppSession(initialLanguage: await loadAppLanguage()));
}

/// The app root. A session runs from sign-in to sign-out (or an expired token); each one
/// gets its own provider container and router, so nothing an account loaded — profile,
/// sessions, logs, challenge, coach — survives into the next account's session.
///
/// Resetting providers in place doesn't work: Riverpod keeps a provider's last value while
/// it reloads, and the screens still on the way out refetch with no token, leaving the
/// previous account's data (or that 401) cached for the next sign-in.
class AppSession extends StatefulWidget {
  const AppSession({super.key, required this.initialLanguage, this.overrides = const []});

  final AppLanguage initialLanguage;

  /// Applied to every session's container (tests: fake APIs).
  final List<Override> overrides;

  @override
  State<AppSession> createState() => _AppSessionState();
}

class _AppSessionState extends State<AppSession> {
  late ProviderContainer _container;
  late GoRouter _router;
  int _generation = 0;
  SessionEndReason? _lastEnd;
  StreamSubscription<SessionEndReason>? _sessionEnded;

  @override
  void initState() {
    super.initState();
    _container = _newContainer(widget.initialLanguage);
    _router = createAppRouter();
    // The one place that reacts to a session ending — an expired/invalid token (any 401,
    // detected in ApiHttp) or an explicit sign-out. Screens never handle 401 themselves.
    _sessionEnded = SessionEvents.stream.listen(_onSessionEnded);
  }

  ProviderContainer _newContainer(AppLanguage language) => ProviderContainer(overrides: [
    ...widget.overrides,
    initialAppLanguageProvider.overrideWithValue(language),
  ]);

  void _onSessionEnded(SessionEndReason reason) {
    final oldContainer = _container;
    final oldRouter = _router;
    setState(() {
      // The language is a device setting, not the account's: carry it over.
      _container = _newContainer(oldContainer.read(appLanguageProvider));
      _router = createAppRouter();          // starts at /auth; the token is already cleared
      _generation++;
      _lastEnd = reason;
    });
    // The old tree is unmounted in the next frame; then nothing listens to these.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldContainer.dispose();
      oldRouter.dispose();
    });
  }

  @override
  void dispose() {
    _sessionEnded?.cancel();
    _container.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    key: ValueKey(_generation),
    container: _container,
    child: MirrorApp(router: _router, sessionExpired: _lastEnd == SessionEndReason.expired),
  );
}

class MirrorApp extends ConsumerStatefulWidget {
  const MirrorApp({super.key, required this.router, this.sessionExpired = false});

  final GoRouter router;

  /// The previous session ended because its token expired: say so once on the login screen.
  final bool sessionExpired;

  @override
  ConsumerState<MirrorApp> createState() => _MirrorAppState();
}

class _MirrorAppState extends ConsumerState<MirrorApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // A new session has no page until the router's (async) redirect resolves, and a
    // snackbar needs a page's Scaffold: show the notice once the first page is built.
    if (widget.sessionExpired) widget.router.routerDelegate.addListener(_onFirstPage);
  }

  void _onFirstPage() {
    widget.router.routerDelegate.removeListener(_onFirstPage);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The messenger sits below MaterialApp's Localizations, so its context has S.
      final messengerContext = _messengerKey.currentContext;
      if (!mounted || messengerContext == null) return;
      _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(S.of(messengerContext).sessionExpired)));
    });
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onFirstPage);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(appLanguageProvider);
    return MaterialApp.router(
      title: '3D Mirror',
      debugShowCheckedModeBanner: false,
      theme: MirrorTheme.light,
      routerConfig: widget.router,
      scaffoldMessengerKey: _messengerKey,
      // null = follow the device; resolveAppLocale maps it to zh/en, falling back to zh.
      locale: language.locale,
      supportedLocales: kSupportedLocales,
      localeListResolutionCallback: (preferred, _) => resolveAppLocale(preferred),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
