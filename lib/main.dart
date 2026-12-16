import 'dart:ui';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/ui/tokens/vsp_tokens.dart';
import 'core/utils/device_performance.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/language_provider.dart';
import 'core/providers/auth_provider.dart' as app_auth;
import 'core/providers/stadium_provider.dart';
import 'core/providers/booking_provider.dart';
import 'core/services/notification_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'core/services/logger_service.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:app_links/app_links.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/vsp_time_service.dart';
import 'core/navigation/app_router.dart';
import 'core/navigation/deep_link_replay_queue.dart';
import 'dart:async';

import 'package:flutter_web_plugins/url_strategy.dart';
import 'core/config/app_env.dart';
import 'core/utils/deep_link_helper.dart';
import 'core/services/secure_storage_service.dart';
import 'core/services/remote_config_service.dart';
import 'shared/widgets/vsp_network_banner.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class _StartupLoadingApp extends StatelessWidget {
  const _StartupLoadingApp();
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.darkTheme,
    home: const Scaffold(
      backgroundColor: VSPColors.background,
      body: Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('VSP', style: TextStyle(color: VSPColors.accent, fontSize: 40, fontWeight: FontWeight.bold)),
          SizedBox(height: VSPSpacing.lg),
          CircularProgressIndicator(color: VSPColors.accent),
        ],
      )),
    ),
  );
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        backgroundColor: VSPColors.background,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(VSPSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.warning_2_copy, size: 72, color: VSPColors.error),
                SizedBox(height: VSPSpacing.lg),
                Text('تعذّر الاتصال بـ VSP.',
                  style: TextStyle(color: VSPColors.textPrimary, fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center),
                SizedBox(height: VSPSpacing.sm),
                Text('تحقق من اتصالك بالإنترنت وحاول مرة أخرى.',
                  style: TextStyle(color: VSPColors.textSecondary),
                  textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  VSPLogger.i('Handling a background FCM message: ${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Render immediately, even if a platform plugin or network is slow.
  runApp(const _StartupLoadingApp());
  try {
    await DevicePerformance.init().timeout(const Duration(seconds: 3));
    usePathUrlStrategy();
  } catch (e) {
    VSPLogger.w('Noncritical device initialization: $e');
  }
 
  try {
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      publishableKey: AppEnv.supabaseAnonKey,
    ).timeout(const Duration(seconds: 8));
    VSPLogger.i("Supabase initialized securely");
    unawaited(VSPTimeService.syncWithServer());
  } catch (e, stack) {
    VSPLogger.e("Supabase initialization failed: $e", e, stack);
    runApp(_StartupFailureApp(message: e.toString()));
    return;
  }

  // Demo builds must not initialize production Firebase.
  if (!AppEnv.isDemo) {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 8));
    VSPLogger.i("Firebase initialized successfully");
    try {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    } catch (e) {
      VSPLogger.w("Firebase Messaging handler notice: $e");
    }
  } catch (e) {
    VSPLogger.w("Firebase auxiliary initialization notice: $e");
  }
  }
  
  // Initialize Remote Config & App Feature Engine (non-blocking offline safe)
  // Remote config must not delay the first navigable screen.
  final configService = RemoteConfigService();
  unawaited(configService.initialize().timeout(const Duration(seconds: 5)).catchError((Object e) {
    VSPLogger.w('RemoteConfig initialization notice (using defaults): $e');
  }));
 
 // System UI Style
 SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
 SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
 statusBarColor: Colors.transparent,
 statusBarIconBrightness: Brightness.light,
 systemNavigationBarColor: Colors.transparent,
 systemNavigationBarDividerColor: Colors.transparent,
 ));

  // Global Crash Boundary & Logging Handlers
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    final isFontError = details.exception.toString().contains('loadFont') ||
        details.exception.toString().contains('GoogleFonts');
    if (isFontError) {
      VSPLogger.w('Font loader non-fatal notice: ${details.exception}');
      try {
        if (!AppEnv.isDemo) FirebaseCrashlytics.instance.recordFlutterError(details, fatal: false);
      } catch (_) {}
      return;
    }
    VSPLogger.e('Uncaught Flutter Error: ${details.exception}', details.exception, details.stack);
    try {
      if (!AppEnv.isDemo) FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    } catch (_) {}
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    VSPLogger.e('Uncaught Platform Error: $error', error, stack);
    try {
      if (!AppEnv.isDemo) FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    } catch (_) {}
    return true;
  };

 ErrorWidget.builder = (FlutterErrorDetails details) {
 // Log to Crashlytics for internal tracking - never expose to UI
 try {
   if (!AppEnv.isDemo) {
      FirebaseCrashlytics.instance.recordError(
        details.exception,
        details.stack,
        reason: 'Flutter ErrorWidget caught',
        fatal: false,
      );
    }
 } catch (_) {}

 return Scaffold(
 backgroundColor: VSPColors.background,
 body: Center(
 child: Padding(
 padding: const EdgeInsets.all(VSPSpacing.xl),
 child: Column(
 mainAxisAlignment: MainAxisAlignment.center,
 children: [
 const Icon(Iconsax.warning_2_copy, size: 80, color: VSPColors.error),
 const SizedBox(height: VSPSpacing.xl),
 const Text(
 'حدث خطأ غير متوقع',
 style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
 textAlign: TextAlign.center,
 ),
 const SizedBox(height: VSPSpacing.sm),
 const Text(
 'حاول مرة أخرى أو تواصل مع الدعم الفني.',
 textAlign: TextAlign.center,
 style: TextStyle(color: VSPColors.textSecondary, fontSize: 14),
 ),
 const SizedBox(height: VSPSpacing.md),
 const Text(
 'We encountered an unexpected error. Our team has been notified and we are working on it.',
 textAlign: TextAlign.center,
 style: TextStyle(color: VSPColors.textSecondary),
 ),
 const SizedBox(height: VSPSpacing.xl),
 ElevatedButton(
 onPressed: () {
 final ctx = navigatorKey.currentContext;
 if (ctx != null) {
 ctx.go('/');
 }
 },
 style: ElevatedButton.styleFrom(
 backgroundColor: VSPColors.accent,
 foregroundColor: Colors.black,
 padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
 ),
 child: const Text('Try Again', style: TextStyle(fontWeight: FontWeight.bold)),
 ),
 ],
 ),
 ),
 ),
 );
 };

 runApp(const VSPApplication());

 // Background non-critical services (Notifications & Crashlytics)
 if (!AppEnv.isDemo) {
   unawaited(
     NotificationService().initialize(navigatorKey).catchError((e) {
       VSPLogger.w(" Warning: Notification service failed to initialize: $e");
     }),
   );
 }
}

class VSPApplication extends StatelessWidget {
 const VSPApplication({super.key});

 @override
 Widget build(BuildContext context) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ChangeNotifierProvider(create: (_) => app_auth.AuthProvider()),
      ChangeNotifierProvider(create: (_) => StadiumProvider()),
      ChangeNotifierProvider(create: (_) => BookingProvider()),
      ChangeNotifierProvider.value(value: RemoteConfigService()),
    ],
    child: const _MaterialAppWithRouter(),
  );
 }
}

class _MaterialAppWithRouter extends StatefulWidget {
 const _MaterialAppWithRouter();

 @override
 State<_MaterialAppWithRouter> createState() => _MaterialAppWithRouterState();
}

class _MaterialAppWithRouterState extends State<_MaterialAppWithRouter> {
 late final GoRouter _router;
 late final app_auth.AuthProvider _authProvider;
 final _deepLinkQueue = DeepLinkReplayQueue();
 bool _replayScheduled = false;
 static const _pendingLinkKey = 'pending_deep_link';
 late final AppLinks _appLinks;
 StreamSubscription<Uri>? _linkSubscription;
 StreamSubscription<AuthState>? _authSub;

 @override
 void initState() {
 super.initState();
 _authProvider = context.read<app_auth.AuthProvider>();
 _router = AppRouter.createRouter(_authProvider, navigatorKey);
 _authProvider.addListener(_schedulePendingDeepLink);
 _router.routeInformationProvider.addListener(_schedulePendingDeepLink);
 _initDeepLinks();

    // Listen to Supabase Auth State changes for Password Recovery
    try {
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          debugPrint(' Password recovery event triggered! Routing to /set-new-password');
          _router.go('/set-new-password');
          return;
        }
        if (data.event == AuthChangeEvent.signedIn || data.event == AuthChangeEvent.tokenRefreshed) {
          _schedulePendingDeepLink();
        }
      });
    } catch (e) {
      debugPrint(' Supabase auth listener warning: $e');
    }
 }

 void _initDeepLinks() {
   _appLinks = AppLinks();
   unawaited(_appLinks.getInitialLink().then((uri) {
     if (!mounted) return;
     if (uri != null) _queueIncomingLink(uri);
     _schedulePendingDeepLink();
   }, onError: (Object _) => VSPLogger.w('Could not read the initial app link')));
   _linkSubscription = _appLinks.uriLinkStream.listen(
     _queueIncomingLink,
     onError: (Object _) => VSPLogger.w('App link stream unavailable'),
   );
 }

 bool get _canDeliverDeepLink {
   if (!mounted || _authProvider.isInitializing ||
       !_authProvider.isAuthenticated || _authProvider.isGhostUser ||
       navigatorKey.currentContext == null ||
       context.read<RemoteConfigService>().isMaintenanceMode) {
     return false;
   }
   final user = _authProvider.userModel;
   if (user == null || !user.isRegistrationComplete ||
       !user.isEmailVerified || user.isBlocked) {
     return false;
   }
   if (!_authProvider.isAdmin) {
     final phoneDigits = (user.phone ?? '').replaceAll(RegExp(r'\D'), '');
     if (phoneDigits.length < 9 || phoneDigits.length > 12) return false;
     if (_authProvider.isOwner && (!user.hasStadium || !user.isOnboardingConfirmed)) return false;
   }
   return _router.routeInformationProvider.value.uri.path != '/set-new-password';
 }

 void _schedulePendingDeepLink() {
   if (!mounted || _replayScheduled) return;
   _replayScheduled = true;
   WidgetsBinding.instance.addPostFrameCallback((_) {
     _replayScheduled = false;
     if (mounted) _queueDeepLinkWork(_replayPendingDeepLink);
   });
 }

 void _queueDeepLinkWork(Future<void> Function() action) {
   unawaited(_deepLinkQueue.serialize(action).catchError((Object _) {
     // Never log invitation codes or OAuth URL parameters.
     VSPLogger.w('App link could not be delivered');
   }));
 }

 void _queueIncomingLink(Uri uri) {
   _queueDeepLinkWork(() async {
     if (!mounted) return;
     if (DeepLinkHelper.isOAuthCallback(uri)) {
       final role = uri.queryParameters['role'];
       if (role == 'owner' || role == 'player') {
         _authProvider.setUserType(role!);
         final prefs = await SharedPreferences.getInstance();
         await prefs.setString('pending_oauth_role', role);
         await SecureStorageService.writeSecure('pending_oauth_role', role);
       }
       return;
     }

     final parsed = DeepLinkHelper.parse(uri);
     final valid = _isDeliverableLink(parsed);
     if (!_canDeliverDeepLink) {
       if (valid) {
         final prefs = await SharedPreferences.getInstance();
         await prefs.setString(_pendingLinkKey, uri.toString());
         if (mounted) _schedulePendingDeepLink();
       }
       return;
     }

     _dispatchDeepLink(valid ? parsed : null);
     if (valid) {
       final prefs = await SharedPreferences.getInstance();
       await prefs.remove(_pendingLinkKey);
     }
   });
 }

 static bool _isDeliverableLink(ParsedDeepLink? parsed) =>
     parsed != null &&
     (parsed.id.isNotEmpty || parsed.type == 'open' || parsed.type == 'payment-complete');

 Future<void> _replayPendingDeepLink() async {
   if (!_canDeliverDeepLink) return;
   final prefs = await SharedPreferences.getInstance();
   if (!_canDeliverDeepLink) return;
   final raw = prefs.getString(_pendingLinkKey);
   if (raw == null || raw.isEmpty) return;
   final uri = Uri.tryParse(raw);
   final parsed = uri == null ? null : DeepLinkHelper.parse(uri);
   _dispatchDeepLink(_isDeliverableLink(parsed) ? parsed : null);
   await prefs.remove(_pendingLinkKey);
 }

 void _dispatchDeepLink(ParsedDeepLink? parsed) {
   final target = parsed?.routePath ?? '/link-unavailable';
   final now = DateTime.now();
   if (_deepLinkQueue.wasJustDispatched(target, now)) return;
   final pushed = _router.push<void>(target);
   _deepLinkQueue.markDispatched(target, now);
   unawaited(pushed.then<void>((_) {}, onError: (Object _, StackTrace _) {
     VSPLogger.w('Navigation could not open a shared link');
   }));
 }

 @override
 void dispose() {
 _linkSubscription?.cancel();
 _authSub?.cancel();
 _authProvider.removeListener(_schedulePendingDeepLink);
 _router.routeInformationProvider.removeListener(_schedulePendingDeepLink);
 _router.dispose();
 super.dispose();
 }

 @override
 Widget build(BuildContext context) {
 final languageProvider = Provider.of<LanguageProvider>(context);
 return MaterialApp.router(
 routerConfig: _router,
 title: 'VSP Demo',
 debugShowCheckedModeBanner: false,
 theme: AppTheme.darkTheme,
 builder: (context, child) => VSPNetworkBanner(child: child ?? const SizedBox()),
 localizationsDelegates: [
 AppLocalizations.delegate,
 GlobalMaterialLocalizations.delegate,
 GlobalWidgetsLocalizations.delegate,
 GlobalCupertinoLocalizations.delegate,
 ],
 supportedLocales: const [
 Locale('en'),
 Locale('ar'),
 ],
 locale: languageProvider.currentLocale,
 );
 }
}
