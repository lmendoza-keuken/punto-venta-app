import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart' as mobile;
import 'package:webview_flutter_windows/webview_flutter_windows.dart' as windows;

class StoreWebViewPage extends StatefulWidget {
  const StoreWebViewPage({super.key});

  static const storeUrl = 'https://tienda.epekuen.com.ar/';

  @override
  State<StoreWebViewPage> createState() => _StoreWebViewPageState();
}

class _StoreWebViewPageState extends State<StoreWebViewPage> {
  mobile.WebViewController? _mobileController;
  windows.WebviewController? _windowsController;
  final _subscriptions = <StreamSubscription<dynamic>>[];

  var _loading = true;
  var _progress = 0;
  String? _error;

  bool get _isWindowsDesktop => !kIsWeb && Platform.isWindows;

  @override
  void initState() {
    super.initState();
    // Esperar el primer frame: evita channel-error de pigeon si el plugin
    // Android aún no terminó de registrarse tras hot restart.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_initWebView());
    });
  }

  @override
  void dispose() {
    unawaited(_tearDownWindows());
    super.dispose();
  }

  Future<void> _initWebView() async {
    await _tearDownWindows();
    _mobileController = null;

    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _progress = 0;
    });

    try {
      if (_isWindowsDesktop) {
        await _initWindows();
      } else if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        await _initMobile();
      } else {
        setState(() {
          _loading = false;
          _error = 'El visor web no está disponible en esta plataforma.';
        });
      }
    } on PlatformException catch (e, st) {
      AppLogger.error('StoreWebView: PlatformException ${e.code}', e, st);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.code == 'channel-error'
            ? 'El visor web no está listo en este dispositivo.\n'
                'Cerrá la app y abrila de nuevo (stop + run, no hot reload).'
            : 'No se pudo iniciar el visor web.\n${e.message ?? e.code}';
      });
    } catch (e, st) {
      AppLogger.error('StoreWebView: init falló', e, st);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudo iniciar el visor web.\n$e';
      });
    }
  }

  Future<void> _tearDownWindows() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
    final controller = _windowsController;
    _windowsController = null;
    if (controller != null) {
      await controller.dispose();
    }
  }

  Future<void> _initMobile() async {
    final controller = mobile.WebViewController();
    // Importante: await (no cascade). setJavaScriptMode es async y en
    // Android dispara pigeon; sin await el PlatformException queda suelto.
    await controller.setJavaScriptMode(mobile.JavaScriptMode.unrestricted);
    await controller.setNavigationDelegate(
      mobile.NavigationDelegate(
        onProgress: (progress) {
          if (!mounted) return;
          setState(() => _progress = progress);
        },
        onPageStarted: (_) {
          if (!mounted) return;
          setState(() {
            _loading = true;
            _error = null;
          });
        },
        onPageFinished: (_) {
          if (!mounted) return;
          setState(() => _loading = false);
        },
        onWebResourceError: (error) {
          final desc = error.description;
          final isOrb = desc.contains('ERR_BLOCKED_BY_ORB');
          final isMainFrame = error.isForMainFrame ?? true;

          // ORB / subrecursos: la SPA igual carga (fonts, media, etc.).
          // No tapar el WebView con la pantalla de error.
          if (isOrb || !isMainFrame) {
            AppLogger.warn(
              'StoreWebView: resource ignored '
              'main=$isMainFrame code=${error.errorCode} desc=$desc',
            );
            return;
          }

          AppLogger.error(
            'StoreWebView: main-frame error '
            'code=${error.errorCode} desc=$desc',
          );
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = desc.isNotEmpty ? desc : 'No se pudo cargar la tienda.';
          });
        },
      ),
    );
    await controller.loadRequest(Uri.parse(StoreWebViewPage.storeUrl));
    if (!mounted) return;
    setState(() => _mobileController = controller);
    AppLogger.info('StoreWebView: mobile cargando ${StoreWebViewPage.storeUrl}');
  }

  Future<void> _initWindows() async {
    final version = await windows.WebviewController.getWebViewVersion();
    if (version == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Falta el runtime de Microsoft Edge WebView2.\n'
            'Instalalo y volvé a abrir la app.';
      });
      return;
    }

    final controller = windows.WebviewController();
    await controller.initialize();
    await controller.setPopupWindowPolicy(
      windows.WebviewPopupWindowPolicy.deny,
    );

    _subscriptions.addAll([
      controller.loadingState.listen((state) {
        if (!mounted) return;
        setState(() {
          _loading = state == windows.LoadingState.loading;
          if (state == windows.LoadingState.navigationCompleted) {
            _progress = 100;
            _error = null;
          }
        });
      }),
      controller.onLoadError.listen((status) {
        // Cancelaciones / abortos suelen ser sub-navegaciones; no tapar la SPA.
        if (status == windows.WebErrorStatus.operationCanceled ||
            status == windows.WebErrorStatus.connectionAborted) {
          AppLogger.warn('StoreWebView: Windows load ignored $status');
          return;
        }
        AppLogger.error('StoreWebView: Windows load error $status');
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'No se pudo cargar la tienda ($status).';
        });
      }),
    ]);

    await controller.loadUrl(StoreWebViewPage.storeUrl);
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() => _windowsController = controller);
    AppLogger.info(
      'StoreWebView: windows WebView2=$version '
      'url=${StoreWebViewPage.storeUrl}',
    );
  }

  Future<void> _reload() async {
    setState(() {
      _error = null;
      _loading = true;
    });

    if (_isWindowsDesktop) {
      final controller = _windowsController;
      if (controller == null || !controller.value.isInitialized) {
        await _initWebView();
        return;
      }
      await controller.reload();
      return;
    }

    final controller = _mobileController;
    if (controller == null) {
      await _initWebView();
      return;
    }
    await controller.reload();
  }

  Future<void> _openExternally() async {
    final uri = Uri.parse(StoreWebViewPage.storeUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir el navegador'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildViewer() {
    if (_error != null) {
      return _StoreError(
        message: _error!,
        onRetry: _reload,
        onOpenExternally: _openExternally,
      );
    }

    if (_isWindowsDesktop) {
      final controller = _windowsController;
      if (controller == null || !controller.value.isInitialized) {
        return const Center(child: CircularProgressIndicator());
      }
      return windows.Webview(controller);
    }

    final controller = _mobileController;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return mobile.WebViewWidget(controller: controller);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _buildViewer()),
          if (_loading && _progress > 0 && _progress < 100)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: _progress / 100,
                minHeight: 2,
              ),
            ),
        ],
      ),
    );
  }
}

class _StoreError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onOpenExternally;

  const _StoreError({
    required this.message,
    required this.onRetry,
    required this.onOpenExternally,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48),
              const SizedBox(height: 16),
              Text(
                'No se pudo cargar la tienda',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onOpenExternally,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Abrir en navegador'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
