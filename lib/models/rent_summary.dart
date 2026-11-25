import 'rental_models.dart';

/// An overpayment or a former tenant's payment must not hide another balance.
class RentSummary {
  RentSummary(
      List<Tenant> tenants, List<RentPayment> payments, DateTime month) {
    final active = tenants
        .where((t) =>
            t.active &&
            !DateTime(t.joinedAt.year, t.joinedAt.month)
                .isAfter(DateTime(month.year, month.month)))
        .toList();
    final paid = <String, int>{};
    for (final payment in payments.where((p) => p.month == monthKey(month))) {
      paid.update(payment.tenantId, (value) => value + payment.amount,
          ifAbsent: () => payment.amount);
    }
    expected = active.fold(0, (sum, tenant) => sum + tenant.rent);
    collected = payments
        .where((p) => p.month == monthKey(month))
        .fold(0, (sum, payment) => sum + payment.amount);
    pending = active.fold(
        0,
        (sum, tenant) =>
            sum + (tenant.rent - (paid[tenant.id] ?? 0)).clamp(0, tenant.rent));
    final covered = expected - pending;
    collectionPercent = expected == 0 ? 0 : (covered / expected * 100).round();
  }

  late final int expected, collected, pending, collectionPercent;
}
