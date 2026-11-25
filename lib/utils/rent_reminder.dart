import 'package:intl/intl.dart';
import '../models/rental_models.dart';
import 'rent_schedule.dart';

class RentReminder {
  RentReminder(this.tenant, List<RentPayment> payments, DateTime now) {
    month = tenant.billedInMonth(now)
        ? DateTime(now.year, now.month)
        : tenant.firstDueDate;
    dueDate = tenant.dueDateInMonth(month);
    final paid = payments
        .where((p) =>
            !p.deleted && p.tenantId == tenant.id && p.month == monthKey(month))
        .fold(0, (sum, payment) => sum + payment.amount);
    outstanding = (tenant.rent - paid).clamp(0, tenant.rent);
  }
  final Tenant tenant;
  late final DateTime month, dueDate;
  late final int outstanding;

  String get message => 'नमस्ते ${tenant.name} जी,\n\n'
      '${tenant.propertyName} में आपके कमरे (नंबर ${tenant.roomNo}) का किराया ${DateFormat('dd/MM/yyyy').format(dueDate)} को देय है।\n'
      'बाकी राशि: ₹${NumberFormat('#,##,##0', 'en_IN').format(outstanding)} (${monthLabel(month)})।\n\n'
      'कृपया किराया जमा कर दें। यदि भुगतान कर दिया है, तो उसकी रसीद मकान मालिक को भेज दें।\n\n'
      'धन्यवाद,\nRoomRent Manager\n'
      'रिमाइंडर बंद कराने के लिए मकान मालिक से संपर्क करें।';

  Uri? get whatsappUri {
    final phone = normalizeWhatsAppPhone(tenant.phone);
    return phone == null
        ? null
        : Uri.https('wa.me', '/${phone.substring(1)}', {'text': message});
  }
}
