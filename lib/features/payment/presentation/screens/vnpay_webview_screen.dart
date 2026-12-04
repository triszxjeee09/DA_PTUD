import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
          onWebResourceError: (_) {
            if (!mounted || _handledReturnUrl) {
              return;
            }

            setState(() {
              _isLoading = false;
              _hasError = true;
            });
          },
          onNavigationRequest: (request) {
            _handleReturnUrl(request.url);
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(paymentUri);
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
  const _PaymentPageError({this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Không thể tải trang thanh toán',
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
