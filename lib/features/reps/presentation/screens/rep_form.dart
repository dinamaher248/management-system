import 'package:flutter/material.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';

/// إضافة / تعديل مندوب في التيم.
class RepForm extends StatefulWidget {
  const RepForm({super.key, this.rep});

  /// Null adds a new rep; a row edits it.
  final RepRow? rep;

  @override
  State<RepForm> createState() => _RepFormState();
}

class _RepFormState extends State<RepForm> with FormSaver {
  late final _name = TextEditingController(text: widget.rep?.name ?? '');
  late final _phone = TextEditingController(text: widget.rep?.phone ?? '');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rep = widget.rep;
    return AppFormScreen(
      title: rep == null ? 'مندوب جديد' : 'تعديل مندوب',
      saving: saving,
      error: error,
      onSave: () => save(() async {
        final ops = di.sl<OperationsService>();
        if (rep == null) {
          await ops.addRep(name: _name.text, phone: textOf(_phone));
        } else {
          await ops.updateRep(rep.id, name: _name.text, phone: textOf(_phone));
        }
      }),
      fields: [
        AppTextField(label: 'اسم المندوب', controller: _name),
        AppTextField(label: 'الهاتف', controller: _phone),
      ],
    );
  }
}
