import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/ticket_category_model.dart';

class CategoryFormDialog extends StatefulWidget {
  final String eventId;
  final TicketCategoryModel? category;

  const CategoryFormDialog({
    super.key,
    required this.eventId,
    this.category,
  });

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _quotaController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _priceController = TextEditingController(
      text: widget.category != null ? widget.category!.price.toString() : '',
    );
    _quotaController = TextEditingController(
      text: widget.category != null ? widget.category!.quota.toString() : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quotaController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final price = int.parse(_priceController.text.trim().replaceAll(RegExp(r'[^\d]'), ''));
      final quota = int.parse(_quotaController.text.trim());

      final now = DateTime.now();
      final category = TicketCategoryModel(
        id: widget.category?.id ?? const Uuid().v4(),
        eventId: widget.eventId,
        name: _nameController.text.trim(),
        price: price,
        quota: quota,
        isDeleted: widget.category?.isDeleted ?? false,
        createdAt: widget.category?.createdAt ?? now,
      );

      Navigator.of(context).pop(category);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.category != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Kategori Tiket' : 'Tambah Kategori Tiket'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori *',
                  hintText: 'Misal: VIP, Festival, Presale 1',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama kategori wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga Tiket (Rp) *',
                  hintText: 'Misal: 500000',
                  prefixIcon: Icon(Icons.attach_money_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Harga tiket wajib diisi';
                  }
                  final p = int.tryParse(value.trim().replaceAll(RegExp(r'[^\d]'), ''));
                  if (p == null || p < 0) {
                    return 'Harga tiket harus berupa angka valid >= 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quotaController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Kuota Tiket *',
                  hintText: 'Misal: 100',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Kuota tiket wajib diisi';
                  }
                  final q = int.tryParse(value.trim());
                  if (q == null || q < 0) {
                    return 'Kuota tiket harus berupa angka valid >= 0';
                  }
                  return null;
                },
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
