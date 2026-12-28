import 'package:flutter/material.dart';

import '../models/supplier_model.dart';
import '../services/supplier_firebase_service.dart';

class SupplierManagementScreen extends StatefulWidget {
  const SupplierManagementScreen({super.key});

  @override
  State<SupplierManagementScreen> createState() => _SupplierManagementScreenState();
}

class _SupplierManagementScreenState extends State<SupplierManagementScreen> {
  final SupplierFirebaseService _service = SupplierFirebaseService.instance;

  final TextEditingController _searchController = TextEditingController();

  String _statusFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SupplierModel> _filterSuppliers(List<SupplierModel> suppliers) {
    final search = _searchController.text.trim().toLowerCase();

    return suppliers.where((supplier) {
      final matchesSearch = supplier.supplierName.toLowerCase().contains(search) || supplier.supplierCode.toLowerCase().contains(search) || supplier.phone.toLowerCase().contains(search) || supplier.contactPerson.toLowerCase().contains(search);

      final matchesStatus = _statusFilter == 'All' || (_statusFilter == 'Active' && supplier.isActive) || (_statusFilter == 'Inactive' && !supplier.isActive);

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _openSupplierForm({SupplierModel? supplier}) async {
    final result = await showDialog<SupplierModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SupplierFormDialog(supplier: supplier),
    );

    if (result == null || !mounted) return;

    try {
      if (supplier == null) {
        await _service.addSupplier(result);
      } else {
        await _service.updateSupplier(result);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(supplier == null ? 'Supplier added successfully.' : 'Supplier updated successfully.'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.red));
    }
  }

  Future<void> _changeSupplierStatus(SupplierModel supplier) async {
    final newStatus = !supplier.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(newStatus ? 'Activate Supplier?' : 'Deactivate Supplier?'),
        content: Text(
          'Are you sure you want to ${newStatus ? 'activate' : 'deactivate'} '
          '${supplier.supplierName}?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm')),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.setSupplierActive(supplier.id, newStatus);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(newStatus ? 'Supplier activated.' : 'Supplier deactivated.')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Widget _summaryCard(String title, int value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 25),
              const SizedBox(height: 12),
              Text(value.toString(), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(title, style: TextStyle(color: Colors.grey.shade700)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: StreamBuilder<List<SupplierModel>>(
        stream: _service.watchSuppliers(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error loading suppliers: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final suppliers = snapshot.data ?? [];

          final activeCount = suppliers.where((s) => s.isActive).length;
          final inactiveCount = suppliers.length - activeCount;

          final filteredSuppliers = _filterSuppliers(suppliers);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Supplier Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Text('Manage your raw material suppliers.', style: TextStyle(color: Colors.grey.shade600)),
                    const SizedBox(height: 18),

                    // Summary cards
                    Row(children: [_summaryCard('Total Suppliers', suppliers.length, Icons.business, Colors.blue), _summaryCard('Active', activeCount, Icons.check_circle_outline, Colors.green), _summaryCard('Inactive', inactiveCount, Icons.pause_circle_outline, Colors.orange)]),

                    const SizedBox(height: 18),

                    // Search and Add Supplier
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Search supplier...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                      icon: const Icon(Icons.clear),
                                    )
                                  : null,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(onPressed: () => _openSupplierForm(), icon: const Icon(Icons.add), label: const Text('Add Supplier')),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Status filter
                    Align(
                      alignment: Alignment.centerLeft,
                      child: DropdownButton<String>(
                        value: _statusFilter,
                        items: ['All', 'Active', 'Inactive'].map((status) => DropdownMenuItem(value: status, child: Text(status))).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _statusFilter = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Supplier list
              Expanded(
                child: filteredSuppliers.isEmpty
                    ? Center(
                        child: Text(suppliers.isEmpty ? 'No suppliers added yet.' : 'No matching suppliers found.', style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredSuppliers.length,
                        itemBuilder: (context, index) {
                          final supplier = filteredSuppliers[index];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: CircleAvatar(
                                backgroundColor: Colors.blue.shade50,
                                child: const Icon(Icons.business, color: Colors.blue),
                              ),
                              title: Text(supplier.supplierName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Code: ${supplier.supplierCode}'),
                                    Text('Phone: ${supplier.phone}'),
                                    if (supplier.contactPerson.isNotEmpty) Text('Contact: ${supplier.contactPerson}'),
                                    if (supplier.city.isNotEmpty) Text('City: ${supplier.city}'),
                                    const SizedBox(height: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                      decoration: BoxDecoration(color: supplier.isActive ? Colors.green.shade50 : Colors.orange.shade50, borderRadius: BorderRadius.circular(20)),
                                      child: Text(
                                        supplier.isActive ? 'Active' : 'Inactive',
                                        style: TextStyle(fontSize: 11, color: supplier.isActive ? Colors.green.shade800 : Colors.orange.shade800, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _openSupplierForm(supplier: supplier);
                                  } else if (value == 'status') {
                                    _changeSupplierStatus(supplier);
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(children: [Icon(Icons.edit, size: 19), SizedBox(width: 8), Text('Edit')]),
                                  ),
                                  PopupMenuItem(
                                    value: 'status',
                                    child: Row(children: [Icon(supplier.isActive ? Icons.pause_circle_outline : Icons.check_circle_outline, size: 19), const SizedBox(width: 8), Text(supplier.isActive ? 'Deactivate' : 'Activate')]),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ADD / EDIT SUPPLIER DIALOG
// -----------------------------------------------------------------------------

class SupplierFormDialog extends StatefulWidget {
  final SupplierModel? supplier;

  const SupplierFormDialog({super.key, this.supplier});

  @override
  State<SupplierFormDialog> createState() => _SupplierFormDialogState();
}

class _SupplierFormDialogState extends State<SupplierFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _phoneController;
  late final TextEditingController _alternatePhoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _gstController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _pincodeController;

  @override
  void initState() {
    super.initState();

    final supplier = widget.supplier;

    _codeController = TextEditingController(text: supplier?.supplierCode ?? '');
    _nameController = TextEditingController(text: supplier?.supplierName ?? '');
    _contactController = TextEditingController(text: supplier?.contactPerson ?? '');
    _phoneController = TextEditingController(text: supplier?.phone ?? '');
    _alternatePhoneController = TextEditingController(text: supplier?.alternatePhone ?? '');
    _emailController = TextEditingController(text: supplier?.email ?? '');
    _gstController = TextEditingController(text: supplier?.gstNumber ?? '');
    _addressController = TextEditingController(text: supplier?.address ?? '');
    _cityController = TextEditingController(text: supplier?.city ?? '');
    _stateController = TextEditingController(text: supplier?.state ?? '');
    _pincodeController = TextEditingController(text: supplier?.pincode ?? '');
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _contactController.dispose();
    _phoneController.dispose();
    _alternatePhoneController.dispose();
    _emailController.dispose();
    _gstController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Widget _field(String label, TextEditingController controller, {bool required = false, TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label is required.';
                }
                return null;
              }
            : null,
      ),
    );
  }

  void _saveSupplier() {
    if (!_formKey.currentState!.validate()) return;

    final oldSupplier = widget.supplier;

    final supplier = SupplierModel(id: oldSupplier?.id ?? '', supplierCode: _codeController.text.trim().toUpperCase(), supplierName: _nameController.text.trim(), contactPerson: _contactController.text.trim(), phone: _phoneController.text.trim(), alternatePhone: _alternatePhoneController.text.trim(), email: _emailController.text.trim(), gstNumber: _gstController.text.trim().toUpperCase(), address: _addressController.text.trim(), city: _cityController.text.trim(), state: _stateController.text.trim(), pincode: _pincodeController.text.trim(), isActive: oldSupplier?.isActive ?? true, createdAt: oldSupplier?.createdAt, createdBy: oldSupplier?.createdBy ?? '');

    Navigator.pop(context, supplier);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.supplier == null ? 'Add Supplier' : 'Edit Supplier'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field('Supplier Code', _codeController, required: true),
                _field('Supplier Name', _nameController, required: true),
                _field('Contact Person', _contactController),
                _field('Phone Number', _phoneController, required: true, keyboardType: TextInputType.phone),
                _field('Alternate Phone', _alternatePhoneController, keyboardType: TextInputType.phone),
                _field('Email', _emailController, keyboardType: TextInputType.emailAddress),
                _field('GST Number', _gstController),
                _field('Address', _addressController, maxLines: 2),
                _field('City', _cityController),
                _field('State', _stateController),
                _field('PIN Code', _pincodeController, keyboardType: TextInputType.number),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton.icon(onPressed: _saveSupplier, icon: const Icon(Icons.save), label: const Text('Save Supplier')),
      ],
    );
  }
}
