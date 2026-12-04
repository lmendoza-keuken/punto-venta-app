import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:punto_venta_app/features/app_update/android/play_store_update_service.dart';
import 'package:punto_venta_app/features/app_update/presentation/widgets/play_flexible_update_banner.dart';

class AndroidPlayUpdateHost extends StatefulWidget {
  const AndroidPlayUpdateHost({super.key, required this.child});

  final Widget child;

  @override
  State<AndroidPlayUpdateHost> createState() => _AndroidPlayUpdateHostState();
}

class _AndroidPlayUpdateHostState extends State<AndroidPlayUpdateHost>
    with WidgetsBindingObserver {
  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_isAndroid) {
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdate());
    }
  }

  @override
  void dispose() {
    if (_isAndroid) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkForUpdate();
    }
  }

  Future<void> _checkForUpdate() async {
    if (!_isAndroid || !mounted) return;
    await PlayStoreUpdateService.checkAndHandleAppUpdate(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAndroid) return widget.child;

    return Stack(
      children: [
        widget.child,
        const PlayFlexibleUpdateBanner(),
      ],
    );
  }
}
