import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

import '../../../data/api/order_api.dart';
import '../../../data/model/product_model.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Stream<List<Map<String, dynamic>>> _orders = OrderApi().watchOrders();

  AppLocalizations get l => AppLocalizations.of(context)!;

  // اسم الحالة ولونها وأيقونتها
  (String, Color, IconData) _statusInfo(String status) {
    return switch (status.toLowerCase()) {
      'pending' => (l.pending, Colors.orange, Icons.schedule),
      'processing' => (l.processing, Colors.blue, Icons.sync),
      'shipped' => (l.shipped, Colors.purple, Icons.local_shipping_outlined),
      'delivered' => (l.delivered, Colors.green, Icons.check_circle_outline),
      'completed' => (l.completed, Colors.green, Icons.task_alt),
      'cancelled' => (l.cancelled, Colors.red, Icons.cancel_outlined),
      _ => (status, Colors.grey, Icons.info_outline),
    };
  }

  Future<void> _confirmAndRun({
    required String title,
    required String message,
    required String confirmText,
    required Future<void> Function() action,
    required String success,
    required String failure,
  }) async {
    final noText = l.no;
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(noText),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmText, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await action();
      messenger.showSnackBar(
        SnackBar(content: Text(success), backgroundColor: Colors.green),
      );
    } catch (e) {
      debugPrint('Order action failed: $e');
      messenger.showSnackBar(
        SnackBar(content: Text(failure), backgroundColor: Colors.red),
      );
    }
  }

  void _cancelOrder(String orderId) {
    _confirmAndRun(
      title: l.cancelOrder,
      message: l.cancelOrderConfirmation,
      confirmText: l.yesCancel,
      action: () => OrderApi().cancelOrder(orderId),
      success: l.orderCancelledSuccessfully,
      failure: l.failedToCancelOrder,
    );
  }

  void _deleteOrder(String orderId) {
    final loginText = l.pleaseLoginFirst;

    _confirmAndRun(
      title: l.deleteOrder,
      message: l.deleteOrderConfirmation,
      confirmText: l.yesDelete,
      action: () async {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) throw Exception(loginText);

        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('orders')
            .doc(orderId)
            .delete();
      },
      success: l.orderDeletedSuccessfully,
      failure: l.failedToDeleteOrder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(l.myOrders), centerTitle: true),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _orders,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryColor),
            );
          }

          if (snapshot.hasError) {
            return _buildMessage(
              Icons.error_outline,
              l.failedToLoadOrders,
              action: ElevatedButton.icon(
                onPressed: () {
                  setState(() => _orders = OrderApi().watchOrders());
                },
                icon: const Icon(Icons.refresh),
                label: Text(l.tryAgain),
              ),
            );
          }

          final orders = snapshot.data ?? [];

          if (orders.isEmpty) {
            return _buildMessage(
              Icons.receipt_long_outlined,
              l.noOrdersYet,
              subtitle: l.ordersWillAppearHere,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) => _buildCard(orders[index]),
          );
        },
      ),
    );
  }

  Widget _buildMessage(
    IconData icon,
    String title, {
    String? subtitle,
    Widget? action,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: AppColors.primaryColor.withValues(alpha: 0.1),
              child: Icon(icon, size: 55, color: AppColors.primaryColor),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle, textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 20), action],
          ],
        ),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> order) {
    final colors = Theme.of(context).colorScheme;
    final orderId = order['id']?.toString() ?? '';
    final status = order['status']?.toString() ?? 'Pending';
    final lower = status.toLowerCase();
    final total = (order['totalPrice'] as num?)?.toDouble() ?? 0;
    final (statusText, statusColor, statusIcon) = _statusInfo(status);

    final products = (order['products'] as List? ?? [])
        .whereType<Map>()
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    final createdAt = order['createdAt'];
    final date = createdAt is Timestamp
        ? createdAt.toDate()
        : createdAt is DateTime
        ? createdAt
        : null;
    final dateText = date == null
        ? l.dateUnavailable
        : '${date.day}/${date.month}/${date.year}';

    // مراحل الطلب بالترتيب
    const steps = ['pending', 'processing', 'shipped', 'delivered'];
    final step = lower == 'completed' ? 3 : steps.indexOf(lower);

    final canCancel = lower == 'pending' || lower == 'processing';
    final canDelete = const [
      'cancelled',
      'delivered',
      'completed',
    ].contains(lower);
    final muted = TextStyle(color: colors.onSurfaceVariant, fontSize: 12);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // الهيدر بلون الحالة
          Container(
            padding: const EdgeInsets.all(16),
            color: statusColor.withValues(alpha: 0.12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: statusColor,
                  child: Icon(statusIcon, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusText,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(dateText, style: muted),
                    ],
                  ),
                ),
                Text(
                  '\$${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.primaryColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (step >= 0) ...[
                  Row(
                    children: [
                      for (var i = 0; i < steps.length; i++)
                        Expanded(
                          child: Container(
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i <= step
                                  ? statusColor
                                  : colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                for (final product in products)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(
                        alpha: 0.4,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Image.network(
                            product.image,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.image_not_supported_outlined,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${product.quantity} × '
                                '\$${product.price.toStringAsFixed(2)}',
                                textDirection: TextDirection.ltr,
                                style: muted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Text('${l.orderId}: $orderId', style: muted),
                if (orderId.isNotEmpty && (canCancel || canDelete)) ...[
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => canCancel
                        ? _cancelOrder(orderId)
                        : _deleteOrder(orderId),
                    icon: Icon(
                      canCancel
                          ? Icons.cancel_outlined
                          : Icons.delete_outline,
                      size: 18,
                    ),
                    label: Text(canCancel ? l.cancelOrder : l.deleteOrder),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red.withValues(alpha: 0.1),
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}