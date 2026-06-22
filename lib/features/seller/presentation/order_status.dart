import 'package:flutter/material.dart';

/// Lifecycle of an order placed via the manual UPI-QR flow.
///
/// pending   -> user tapped "I've Paid", awaiting seller verification
/// approved  -> seller confirmed the credit in their bank/UPI app
/// rejected  -> seller could not find/verify the payment
/// shipped   -> seller has dispatched the order
/// delivered -> order completed
enum OrderStatus { pending, approved, rejected, shipped, delivered }

extension OrderStatusX on OrderStatus {
  static OrderStatus fromString(String? value) {
    return OrderStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => OrderStatus.pending,
    );
  }

  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending Verification';
      case OrderStatus.approved:
        return 'Payment Approved';
      case OrderStatus.rejected:
        return 'Payment Rejected';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }

  String get shortLabel {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.approved:
        return 'Approved';
      case OrderStatus.rejected:
        return 'Rejected';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }

  String get userMessage {
    switch (this) {
      case OrderStatus.pending:
        return 'We\'ve received your payment confirmation and are verifying it. This usually takes a little while.';
      case OrderStatus.approved:
        return 'Your payment has been verified. Your order is being prepared.';
      case OrderStatus.rejected:
        return 'We couldn\'t verify this payment. Please contact support with your payment screenshot.';
      case OrderStatus.shipped:
        return 'Your order is on its way!';
      case OrderStatus.delivered:
        return 'Your order has been delivered. Enjoy!';
    }
  }

  Color get color {
    switch (this) {
      case OrderStatus.pending:
        return const Color(0xFFF59E0B);
      case OrderStatus.approved:
        return const Color(0xFF3B82F6);
      case OrderStatus.rejected:
        return const Color(0xFFEF4444);
      case OrderStatus.shipped:
        return const Color(0xFF8B5CF6);
      case OrderStatus.delivered:
        return const Color(0xFF10B981);
    }
  }

  Color get bgColor {
    switch (this) {
      case OrderStatus.pending:
        return const Color(0xFFFFFBEB);
      case OrderStatus.approved:
        return const Color(0xFFEFF6FF);
      case OrderStatus.rejected:
        return const Color(0xFFFEF2F2);
      case OrderStatus.shipped:
        return const Color(0xFFF5F3FF);
      case OrderStatus.delivered:
        return const Color(0xFFECFDF5);
    }
  }

  IconData get icon {
    switch (this) {
      case OrderStatus.pending:
        return Icons.hourglass_top_rounded;
      case OrderStatus.approved:
        return Icons.verified_rounded;
      case OrderStatus.rejected:
        return Icons.cancel_rounded;
      case OrderStatus.shipped:
        return Icons.local_shipping_rounded;
      case OrderStatus.delivered:
        return Icons.task_alt_rounded;
    }
  }

  /// Linear happy-path order used to render the tracking stepper.
  static const List<OrderStatus> timeline = [
    OrderStatus.pending,
    OrderStatus.approved,
    OrderStatus.shipped,
    OrderStatus.delivered,
  ];

  OrderStatus? get next {
    switch (this) {
      case OrderStatus.pending:
        return OrderStatus.approved;
      case OrderStatus.approved:
        return OrderStatus.shipped;
      case OrderStatus.shipped:
        return OrderStatus.delivered;
      case OrderStatus.delivered:
      case OrderStatus.rejected:
        return null;
    }
  }

  String? get nextActionLabel {
    switch (this) {
      case OrderStatus.pending:
        return 'Approve Payment';
      case OrderStatus.approved:
        return 'Mark as Shipped';
      case OrderStatus.shipped:
        return 'Mark as Delivered';
      case OrderStatus.delivered:
      case OrderStatus.rejected:
        return null;
    }
  }
}