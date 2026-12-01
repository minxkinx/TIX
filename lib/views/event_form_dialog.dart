import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../core/theme/app_theme.dart';
import '../models/event_model.dart';

class EventFormDialog extends StatefulWidget {
  final EventModel? event;

  const EventFormDialog({super.key, this.event});

  @override
  State<EventFormDialog> createState() => _EventFormDialogState();
}

class _EventFormDialogState extends State<EventFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _locationController;

  DateTime? _eventDate;
  DateTime? _earlyBirdDeadline;
  final DateFormat _dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.event?.name ?? '');
    _descController = TextEditingController(text: widget.event?.description ?? '');
    _locationController = TextEditingController(text: widget.event?.location ?? '');
    _eventDate = widget.event?.eventDate ?? DateTime.now().add(const Duration(days: 30));
    _earlyBirdDeadline = widget.event?.earlyBirdDeadline ?? DateTime.now().add(const Duration(days: 14));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickEventDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) {
      setState(() {
        _eventDate = picked;
        if (_earlyBirdDeadline != null && _earlyBirdDeadline!.isAfter(_eventDate!)) {
          _earlyBirdDeadline = _eventDate;
        }
      });
    }
  }

  Future<void> _pickEarlyBirdDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _earlyBirdDeadline ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: _eventDate ?? DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) {
      setState(() {
        _earlyBirdDeadline = picked;
      });
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      if (_eventDate == null || _earlyBirdDeadline == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Harap pilih Tanggal Acara dan Batas Early Bird')),
        );
        return;
      }

      if (_earlyBirdDeadline!.isAfter(_eventDate!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Batas Early Bird tidak boleh setelah Tanggal Acara')),
        );
        return;
      }

      final now = DateTime.now();
      final event = EventModel(
        id: widget.event?.id ?? const Uuid().v4(),
        name: _nameController.text.trim(),
        eventDate: _eventDate!,
        earlyBirdDeadline: _earlyBirdDeadline!,
        description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
        location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
        isDeleted: widget.event?.isDeleted ?? false,
        createdAt: widget.event?.createdAt ?? now,
      );

      Navigator.of(context).pop(event);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.event != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Acara' : 'Tambah Acara Baru'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Acara *',
                  hintText: 'Misal: Konser Musik Jazz 2026',
                  prefixIcon: Icon(Icons.festival_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama acara wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined, color: AppTheme.primaryColor),
                title: const Text('Tanggal Acara *', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                subtitle: Text(
                  _eventDate != null ? _dateFormat.format(_eventDate!) : 'Pilih Tanggal',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary),
                ),
                onTap: _pickEventDate,
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.timer_outlined, color: AppTheme.primaryLightColor),
                title: const Text('Batas Early Bird (Diskon 20%) *', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                subtitle: Text(
                  _earlyBirdDeadline != null ? _dateFormat.format(_earlyBirdDeadline!) : 'Pilih Tanggal',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary),
                ),
                onTap: _pickEarlyBirdDeadline,
              ),
              const Divider(),
              const SizedBox(height: 8),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Lokasi Acara',
                  hintText: 'Misal: Lapangan Renon Denpasar',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Acara',
                  hintText: 'Keterangan tambahan acara...',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
