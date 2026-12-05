import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../providers/payment_provider.dart';

class VnPayWebViewScreen extends StatefulWidget {
  const VnPayWebViewScreen({
    super.key,
    required this.paymentUrl,
    required this.orderId,
    required this.orderCode,
  });

  final String paymentUrl;
  final String orderId;
  final String orderCode;

  @override
  State<VnPayWebViewScreen> createState() => _VnPayWebViewScreenState();
}

class _VnPayWebViewScreenState extends State<VnPayWebViewScreen> {
  WebViewController? _controller;
  bool _isLoading = true;
  bool _hasError = false;
  bool _handledReturnUrl = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  void _initializeWebView() {
    final paymentUri = Uri.tryParse(widget.paymentUrl.trim());
    if (paymentUri == null || !paymentUri.hasScheme) {
      _isLoading = false;
      _hasError = true;
      return;
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (!mounted) {
              return;
            }

            setState(() {
              _isLoading = true;
              _hasError = false;
            });
            _handleReturnUrl(url);
          },
          onPageFinished: (url) {
            if (!mounted) {
              return;
            }

            setState(() {
              _isLoading = false;
            });
            _handleReturnUrl(url);
          },
          onWebResourceError: (error) {
            final failedUri = Uri.tryParse(error.url ?? '');
            debugPrint(
              '[VNPAY_WEBVIEW] mainFrame=${error.isForMainFrame} '
              'code=${error.errorCode} description=${error.description} '
              'resource=${failedUri?.host}${failedUri?.path}',
            );
            // Payment pages may fail to load optional images/analytics. Do not
            // replace the whole checkout screen unless its main frame failed.
            if (!mounted ||
                _handledReturnUrl ||
                error.isForMainFrame == false) {
              return;
            }

            setState(() {
              _isLoading = false;
              _hasError = true;
              _loadError = error.description;
            });
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) {
              return NavigationDecision.prevent;
            }
            if (uri.scheme == 'http' || uri.scheme == 'https') {
              _handleReturnUrl(request.url);
              return NavigationDecision.navigate;
            }

            // VNPay may hand off bank links using an Android intent or a
            // bank-specific URI scheme. WebView cannot render those URLs.
            unawaited(_openExternalPaymentLink(request.url));
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(paymentUri);
  }

  Future<void> _openExternalPaymentLink(String url) async {
    final parsed = Uri.tryParse(url);
    if (parsed == null) {
      _showExternalLinkMessage();
      return;
    }

    Uri? appUri = parsed;
    Uri? fallbackUri;
    if (parsed.scheme == 'intent') {
      final marker = url.indexOf('#Intent;');
      if (marker >= 0) {
        final target = url.substring('intent://'.length, marker);
        final intentData = url.substring(marker + '#Intent;'.length);
        final scheme = RegExp(
          r'(?:^|;)scheme=([^;]+)',
        ).firstMatch(intentData)?.group(1);
        final fallback = RegExp(
          r'(?:^|;)S\.browser_fallback_url=([^;]+)',
        ).firstMatch(intentData)?.group(1);

        if (scheme != null && target.isNotEmpty) {
          appUri = Uri.tryParse('$scheme://$target');
        } else {
          appUri = null;
        }
        if (fallback != null) {
          final decodedFallback = Uri.decodeComponent(fallback);
          final candidate = Uri.tryParse(decodedFallback);
          if (candidate != null &&
              (candidate.scheme == 'http' || candidate.scheme == 'https')) {
            fallbackUri = candidate;
          }
        }
      } else {
        appUri = null;
      }
    }

    var opened = false;
    if (appUri != null && appUri.scheme != 'http' && appUri.scheme != 'https') {
      try {
        opened = await launchUrl(appUri, mode: LaunchMode.externalApplication);
      } catch (error) {
        debugPrint('[VNPAY_WEBVIEW] external scheme launch failed: $error');
      }
    }

    if (!opened && fallbackUri != null) {
      try {
        opened = await launchUrl(
          fallbackUri,
          mode: LaunchMode.externalApplication,
        );
      } catch (error) {
        debugPrint('[VNPAY_WEBVIEW] fallback launch failed: $error');
      }
    }

    if (!opened && mounted) {
      _showExternalLinkMessage();
    }
  }

  void _showExternalLinkMessage() {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Không mở được ứng dụng ngân hàng. Hãy quay lại VNPay và chọn phương thức khác.',
        ),
      ),
    );
  }

  void _handleReturnUrl(String url) {
    final uri = Uri.tryParse(url);
    if (_handledReturnUrl ||
        uri == null ||
        !uri.path.endsWith('/payments/vnpay-return')) {
      return;
    }

    _handledReturnUrl = true;
    _verifyReturn(uri.queryParameters);
  }

  Future<void> _verifyReturn(Map<String, String> queryParameters) async {
    final paymentProvider = context.read<PaymentProvider>();
    final result = await paymentProvider.verifyVnPayReturn(queryParameters);
    if (!mounted) {
      return;
    }

    final success = result?.success ?? false;
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.paymentResult,
      arguments: {
        'success': success,
        'orderId': result?.orderId ?? widget.orderId,
        'orderCode': result?.orderCode ?? widget.orderCode,
        'paymentMethod': 'VNPAY',
        'amount': result?.amount,
        'transactionCode': result?.transactionNo,
        'message':
            result?.message ??
            paymentProvider.errorMessage ??
            'Không thể xác minh kết quả thanh toán VNPay. Hãy kiểm tra lại đơn hàng.',
      },
    );
  }

  void _closePayment() {
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.paymentResult,
      arguments: {
        'success': false,
        'orderId': widget.orderId,
        'orderCode': widget.orderCode,
        'paymentMethod': 'VNPAY',
        'message':
            'Bạn đã đóng trang VNPay. Đơn hàng vẫn chờ thanh toán; có thể thử lại trong chi tiết đơn hàng.',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Thanh toán VNPay'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Đóng',
          onPressed: _closePayment,
        ),
      ),
      body: Stack(
        children: [
          if (_hasError || controller == null)
            _PaymentPageError(
              message: _loadError,
              onRetry: controller == null ? null : () => controller.reload(),
            )
          else
            WebViewWidget(controller: controller),
          if (_isLoading && !_hasError)
            const LinearProgressIndicator(
              color: AppTheme.primaryBlue,
              backgroundColor: AppTheme.lightBlue,
            ),
        ],
      ),
    );
  }
}

class _PaymentPageError extends StatelessWidget {
  const _PaymentPageError({this.message, this.onRetry});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message == null || message!.trim().isEmpty
                  ? 'Không thể tải trang thanh toán'
                  : 'Không thể tải trang thanh toán\n${message!.trim()}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Thử tải lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
