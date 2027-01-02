// lib/controllers/coins_controller.dart
import 'dart:convert';
import 'package:urbantutorsapp/services/api_exception.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/models/coin_package.dart';
import 'package:urbantutorsapp/models/my_coins.dart';
import 'package:urbantutorsapp/services/coin_service.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
// lib/controllers/coins_controller.dart
import 'package:razorpay_flutter/razorpay_flutter.dart';

class CoinsController extends GetxController {
  final CoinService _service = CoinService();

  // Packs
  final coins = <CoinPackage>[].obs;
  final loadingCoins = false.obs;
  final errorMessage = ''.obs;

  // Wallet + transactions
  final myCoins = Rxn<MyCoinsData>();
  final txns = <CoinTxn>[].obs;
  final loadingMyCoins = false.obs;
  final myCoinsError = ''.obs;

  // Orders
  final isCreatingOrder = false.obs;

  // Razorpay
  Razorpay? _razorpay;

  @override
  void onInit() {
    super.onInit();
    fetchCoins();
    fetchMyCoins();
    _initRazorpay();
  }

  void _initRazorpay() {
    _razorpay ??= Razorpay();
    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  @override
  void onClose() {
    _razorpay?.clear();
    super.onClose();
  }

  void _toast(BuildContext ctx, String msg) {
    if (!ctx.mounted) return;
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
  }


  /// Start Razorpay checkout
  Future<void> startRazorpayCheckout(
      BuildContext context, CoinPackage pack) async {
    final token = await StorageService.getToken();
    final userId = await StorageService.getUserId();
    if (token == null || userId == null) {
      if (context.mounted) _toast(context, 'Please login');
      return;
    }

    final coinsId = pack.id;

    // Amount in paise
    final amountPaise = (pack.total * 100).round();
    final receipt = 'rcptid_${DateTime.now().millisecondsSinceEpoch}';

    try {
      isCreatingOrder.value = true;

      // 1) Razorpay order (RZP API)
      final rzpOrderId = await _service.createRazorpayOrderDirect(
        amountPaise: amountPaise,
        receipt: receipt,
        notes: {'user_id': userId, 'coins_id': coinsId.toString()},
      );

      // 2) Register order in your backend (prevents “Order Id Miss Match”)
      await _service.registerOrderOnServer(
        token: token,
        userId: userId,
        amountPaise: amountPaise,
        coinsId: coinsId,
        orderId: rzpOrderId,
        receiptId: receipt,
      );
      // 3) Setup callbacks
      _razorpay ??= Razorpay();
      _razorpay!.clear(); // avoid duplicate handlers
      _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS,
          (PaymentSuccessResponse r) async {
        bool ok = false;
        try {
          ok = await _service.verifyRazorpayPayment(
            userId: userId,
            razorpayOrderId: r.orderId ?? '',
            razorpayPaymentId: r.paymentId ?? '',
            razorpaySignature: r.signature ?? '',
            token: token,
          );
        } catch (e) {
          debugPrint('Payment verification error: $e');
        }
        if (context.mounted) {
          _toast(
            context,
            ok
                ? 'Payment successful. Coins added to your wallet.'
                : 'Payment received but could not be verified yet. '
                    'If coins are not credited soon, contact support with '
                    'payment ID ${r.paymentId ?? ''}.',
          );
        }
        await refreshAll(); // reload packs + wallet + txns
      });

      _razorpay!.on(
          Razorpay.EVENT_PAYMENT_ERROR,
          (PaymentFailureResponse r) => _toast(
                context,
                'Payment failed: ${r.message ?? r.code}',
              ));

      _razorpay!.on(
          Razorpay.EVENT_EXTERNAL_WALLET,
          (ExternalWalletResponse r) =>
              _toast(context, 'External wallet: ${r.walletName}'));

      // 4) Open checkout
      final options = {
        'key': CoinService.rzpKeyId,
        'amount': amountPaise,
        'currency': 'INR',
        'name': 'Urban Tutors',
        'description': '${pack.coins} Coins',
        'order_id': rzpOrderId, // <- MUST be the same you registered
        'theme': {'color': '#5AB55E'},
        // 'prefill': {'contact': '9xxxxxxxxx', 'email': 'user@email.com'},
      };
      _razorpay!.open(options);
    } catch (e) {
      if (context.mounted) _toast(context, e.toString());
    } finally {
      isCreatingOrder.value = false;
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse r) async {
    // Verify with backend (mandatory)
    final token = await StorageService.getToken();
    final userId = await StorageService.getUserId();
    if (token == null || userId == null) return;
    bool ok = false;
    try {
      ok = await _service.verifyRazorpayPayment(
        userId: userId,
        razorpayOrderId: r.orderId ?? '',
        razorpayPaymentId: r.paymentId ?? '',
        razorpaySignature: r.signature ?? '',
        token: token,
      );
    } catch (e) {
      debugPrint('Payment verification error: $e');
    }
    if (ok) {
      debugPrint("Payment successful and verified $ok");
      Get.snackbar('Payment', 'Payment successful 🎉');
      // Refresh wallet/txns if you expose these:
      await refreshAll(); // make sure this only updates Rx after first frame
    } else {
      debugPrint("Payment successful and verifiedd $ok");
      Get.snackbar('Payment', 'Verification failed',
          backgroundColor: Colors.red.shade100);
    }
  }

  void _onPaymentError(PaymentFailureResponse r) {
    debugPrint("Payment failed: ${r.code}: ${r.message ?? ''}");
    Get.snackbar('Payment failed', '${r.code}: ${r.message ?? ''}',
        backgroundColor: Colors.red.shade100);
  }

  void _onExternalWallet(ExternalWalletResponse r) {
    debugPrint("External wallet: ${r.walletName ?? ''}");
    Get.snackbar('External wallet', r.walletName ?? '');
  }

  Future<void> fetchCoins() async {
    try {
      loadingCoins.value = true;
      errorMessage.value = '';
      final token = await StorageService.getToken();
      if (token == null || token.trim().isEmpty) {
        coins.clear();
        return;
      }
      final res = await _service.fetchPackages(token: token.trim());
      coins.assignAll(res);
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      loadingCoins.value = false;
    }
  }

  Future<void> fetchMyCoins() async {
    try {
      loadingMyCoins.value = true;
      myCoinsError.value = '';
      final token = await StorageService.getToken();
      final userId = await StorageService.getUserId();
      if (token == null || token.trim().isEmpty || userId == null) {
        myCoins.value = null;
        txns.clear();
        return;
      }
      final data =
          await _service.fetchMyCoins(userId: userId, token: token.trim());
      myCoins.value = data;
      txns.assignAll(data.details);
    } catch (e) {
      myCoinsError.value = e.toString();
    } finally {
      loadingMyCoins.value = false;
    }
  }

  Future<void> refreshAll() async {
    // Dashboards call this while they are being built; changing observable
    // values at that moment is an error, so wait until the build is over.
    await Future<void>.value();
    await Future.wait([fetchCoins(), fetchMyCoins()]);
  }

  // -------------------- QUINCE (kept) --------------------
  Future<void> checkoutQuince(BuildContext context, CoinPackage pack) async {
    final token = await StorageService.getToken();
    final userId = await StorageService.getUserId();
    if (token == null || userId == null) {
      if (context.mounted) _toast(context, 'Please login');
      return;
    }
    try {
      isCreatingOrder.value = true;
      final _ = await _service.createQuinceOrder(
        pack: pack,
        userId: userId,
        token: token,
      );
      // TODO: open URL if your API returns one
    } catch (e) {
      if (context.mounted) _toast(context, e.toString());
    } finally {
      isCreatingOrder.value = false;
    }
  }

  /// Create a Razorpay order directly (TEST keys). Returns order_id like "order_ABC..."
  Future<String> createRazorpayOrderDirect({
    required String keyId,
    required String keySecret,
    required int amountPaise, // integer paise
    String currency = 'INR',
    String? receipt,
  }) async {
    final dio = Dio(BaseOptions(
      baseUrl: 'https://api.razorpay.com/v1/',
      headers: {
        'Authorization':
            'Basic ${base64Encode(utf8.encode('$keyId:$keySecret'))}',
        'Content-Type': 'application/json',
      },
    ));

    final resp = await dio.post('orders', data: {
      'amount': amountPaise,
      'currency': currency,
      'receipt': receipt ?? 'rcpt_${DateTime.now().millisecondsSinceEpoch}',
      'payment_capture': 1,
    });

    if (resp.statusCode == 200 || resp.statusCode == 201) {
      final id = (resp.data['id'] ?? '').toString();
      if (id.isNotEmpty) return id;
    }
    throw ApiException(
        'Failed to create Razorpay order: ${resp.statusCode} ${resp.data}');
  }

  /// Call your `/api/purchasecoins` (already implemented in service)
  Future<bool> verifyRazorpayAndRefresh({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required BuildContext context,
  }) async {
    final token = await StorageService.getToken();
    final userId = await StorageService.getUserId();
    if (token == null || userId == null) {
      if (context.mounted) _toast(context, 'Please login');
      return false;
    }
    try {
      final ok = await _service.verifyRazorpayPayment(
        userId: userId,
        razorpayOrderId: razorpayOrderId,
        razorpayPaymentId: razorpayPaymentId,
        razorpaySignature: razorpaySignature,
        token: token,
      );
      if (ok) await fetchMyCoins();
      return ok;
    } catch (e) {
      if (context.mounted) _toast(context, e.toString());
      return false;
    }
  }
}
