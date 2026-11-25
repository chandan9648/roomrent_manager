import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/rental_models.dart';
import '../services/firestore_service.dart';
import '../utils/rent_schedule.dart';
import '../utils/validation.dart';
import 'rental_form_sheet.dart';

class TenantFormSheet extends StatefulWidget {
  const TenantFormSheet({super.key, required this.properties, this.onSave});
  final List<PropertyUnit> properties;
  final Future<void> Function(Tenant)? onSave;
  @override
  State<TenantFormSheet> createState() => _TenantFormSheetState();
}

class _TenantFormSheetState extends State<TenantFormSheet> {
  final _name = TextEditingController(),
      _phone = TextEditingController(),
      _about = TextEditingController(),
      _room = TextEditingController(),
      _rent = TextEditingController(),
      _deposit = TextEditingController(),
      _date = TextEditingController();
  late String _propertyId = widget.properties.first.id;
  DateTime? _joined;
  bool _consent = false;

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
        context: context,
        initialDate: _joined ?? now,
        firstDate: DateTime(2020),
        lastDate: DateTime(now.year, now.month, now.day));
    if (selected != null && mounted) {
      setState(() {
        _joined = selected;
        _date.text = DateFormat('d MMM yyyy').format(selected);
      });
    }
  }

  @override
  Widget build(BuildContext context) => RentalFormSheet(
        title: 'Add tenant',
        controllers: [_name, _phone, _about, _room, _rent, _deposit, _date],
        saveLabel: 'Save tenant',
        onSave: () async {
          final joined = _joined;
          if (joined == null) return false;
          final property =
              widget.properties.firstWhere((p) => p.id == _propertyId);
          final tenant = Tenant(
              id: '',
              name: _name.text.trim(),
              phone: normalizeWhatsAppPhone(_phone.text)!,
              about: _about.text.trim(),
              propertyId: property.id,
              propertyName: property.name,
              roomNo: _room.text.trim(),
              rent: int.parse(_rent.text.trim()),
              deposit: int.tryParse(_deposit.text.trim()) ?? 0,
              dueDay: joined.day,
              joinedAt: DateTime.utc(joined.year, joined.month, joined.day),
              joinedOn: dateKey(joined),
              firstDueOn: dateKey(firstRentDue(joined)),
              rentSchedule: 'anniversary',
              whatsappReminders: _consent);
          await (widget.onSave ?? FirestoreService.instance.addTenant)(tenant);
          return true;
        },
        children: [
          _field(_name, 'Tenant full name *'),
          _field(_phone, 'Mobile / WhatsApp number *',
              keyboard: TextInputType.phone,
              validator: InputValidation.whatsappPhone,
              helper:
                  'India: 10 digits. International: include +country code.'),
          _field(_about, 'About tenant *',
              validator: (v) => InputValidation.requiredText(v, max: 500),
              helper: 'For example, occupation or a short tenant description.'),
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                controller: _date,
                readOnly: true,
                onTap: _chooseDate,
                validator: (value) => _joined == null
                    ? 'Choose the date the room was given.'
                    : null,
                decoration: const InputDecoration(
                    labelText: 'Room given / move-in date *',
                    suffixIcon: Icon(Icons.calendar_month_rounded)),
              )),
          if (_joined != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                    'First rent due: ${DateFormat('d MMM yyyy').format(firstRentDue(_joined!))}. '
                    'Then every month on day ${_joined!.day}; shorter months use their last day.')),
          DropdownButtonFormField<String>(
            initialValue: _propertyId,
            decoration: const InputDecoration(labelText: 'Property *'),
            items: widget.properties
                .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _propertyId = value);
            },
          ),
          const SizedBox(height: 12),
          _field(_room, 'Room number *',
              validator: (v) => InputValidation.requiredText(v, max: 30)),
          _field(_rent, 'Monthly rent (₹) *',
              keyboard: TextInputType.number,
              validator: (v) => InputValidation.integer(v)),
          _field(_deposit, 'Security deposit (₹)',
              keyboard: TextInputType.number,
              validator: (v) =>
                  InputValidation.integer(v, min: 0, optional: true)),
          FormField<bool>(
              initialValue: false,
              builder: (field) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _consent,
                    title: const Text(
                        'Tenant agreed to monthly WhatsApp rent reminders'),
                    subtitle: const Text(
                        'Enable only after asking the tenant. Automatic messages start after the reminder service is activated.'),
                    onChanged: (value) {
                      field.didChange(value ?? false);
                      setState(() => _consent = value ?? false);
                    },
                  )),
          const SizedBox(height: 12),
        ],
      );

  Widget _field(TextEditingController controller, String label,
          {TextInputType? keyboard,
          String? Function(String?)? validator,
          String? helper}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: controller,
            keyboardType: keyboard,
            validator: validator ?? InputValidation.requiredText,
            decoration: InputDecoration(
                labelText: label, helperText: helper, helperMaxLines: 2),
          ));
}
