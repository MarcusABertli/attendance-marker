import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/vibranza_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/event_duty_repository.dart';
import 'data/repositories/kitchen_duty_repository.dart';
import 'state/auth_controller.dart';
import 'state/event_duty_controller.dart';
import 'state/kitchen_duty_controller.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/screens/login_screen.dart';
import 'ui/widgets/qr_scanner_view.dart';

class VibranzaStaffApp extends StatelessWidget {
  final AuthController authController;
  final EventDutyController eventDutyController;
  final KitchenDutyController kitchenDutyController;
  final QrScannerViewBuilder? scannerBuilder;

  const VibranzaStaffApp({
    super.key,
    required this.authController,
    required this.eventDutyController,
    required this.kitchenDutyController,
    this.scannerBuilder,
  });

  factory VibranzaStaffApp.createDefault({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
    QrScannerViewBuilder? scannerBuilder,
  }) {
    final client = apiClient ?? ApiClient();
    final storage = tokenStorage ?? SecureTokenStorage();
    final authCtrl = AuthController(
      apiClient: client,
      storage: storage,
      authRepository: AuthRepository(client),
    );
    final eventCtrl = EventDutyController(EventDutyRepository(client));
    final kitchenCtrl = KitchenDutyController(KitchenDutyRepository(client));

    return VibranzaStaffApp(
      authController: authCtrl,
      eventDutyController: eventCtrl,
      kitchenDutyController: kitchenCtrl,
      scannerBuilder: scannerBuilder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider<EventDutyController>.value(
          value: eventDutyController,
        ),
        ChangeNotifierProvider<KitchenDutyController>.value(
          value: kitchenDutyController,
        ),
      ],
      child: _AppRootView(scannerBuilder: scannerBuilder),
    );
  }
}

class _AppRootView extends StatefulWidget {
  final QrScannerViewBuilder? scannerBuilder;

  const _AppRootView({this.scannerBuilder});

  @override
  State<_AppRootView> createState() => _AppRootViewState();
}

class _AppRootViewState extends State<_AppRootView> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  AuthStatus? _lastAuthStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthController>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (_lastAuthStatus != auth.status) {
      final wasAuthenticated = _lastAuthStatus == AuthStatus.authenticated;
      _lastAuthStatus = auth.status;
      if (wasAuthenticated && auth.status != AuthStatus.authenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _navKey.currentState?.popUntil((route) => route.isFirst);
        });
      }
    }

    Widget home;
    switch (auth.status) {
      case AuthStatus.initializing:
        home = const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'VIBRANZA // 27',
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
                ),
              ],
            ),
          ),
        );
        break;
      case AuthStatus.unauthenticated:
        home = const LoginScreen();
        break;
      case AuthStatus.authenticated:
        home = DashboardScreen(scannerBuilder: widget.scannerBuilder);
        break;
    }

    return MaterialApp(
      navigatorKey: _navKey,
      title: 'VIBRANZA Staff',
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          MaterialUiCompatibilityBridge(child: child ?? const SizedBox()),
      theme: VibranzaTheme.lightTheme(),
      darkTheme: VibranzaTheme.darkTheme(),
      themeMode: auth.themeMode,
      home: home,
    );
  }
}
