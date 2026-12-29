import 'package:flutter/material.dart';

import '../models/customer_model.dart';
import '../services/customer_firebase_service.dart';

class CustomerManagementScreen extends StatefulWidget {
  const CustomerManagementScreen({super.key});

  @override
  State<CustomerManagementScreen> createState() => _CustomerManagementScreenState();
}

class _CustomerManagementScreenState extends State<CustomerManagementScreen> {
  final CustomerFirebaseService _service = CustomerFirebaseService.instance;

  final TextEditingController _searchController = TextEditingController();

  String _statusFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CustomerModel> _filterCustomers(List<CustomerModel> customers) {
    final search = _searchController.text.trim().toLowerCase();

    return customers.where((customer) {
      final matchesSearch = customer.customerName.toLowerCase().contains(search) || customer.customerCode.toLowerCase().contains(search) || (customer.phone ?? '').toLowerCase().contains(search) || (customer.contactPerson ?? '').toLowerCase().contains(search);

      final matchesStatus = _statusFilter == 'All' || (_statusFilter == 'Active' && customer.isActive) || (_statusFilter == 'Inactive' && !customer.isActive);

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _openCustomerForm({CustomerModel? customer}) async {
    final result = await showDialog<CustomerModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CustomerFormDialog(customer: customer),
    );

    if (result == null || !mounted) return;

    try {
      if (customer == null) {
        await _service.addCustomer(result);
      } else {
        await _service.updateCustomer(result);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(customer == null ? 'Customer added successfully.' : 'Customer updated successfully.'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.red));
    }
  }

  Future<void> _changeCustomerStatus(CustomerModel customer) async {
    final newStatus = !customer.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(newStatus ? 'Activate Customer?' : 'Deactivate Customer?'),
        content: Text(
          'Are you sure you want to ${newStatus ? 'activate' : 'deactivate'} '
          '${customer.customerName}?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm')),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.setCustomerActive(customer.id, newStatus);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(newStatus ? 'Customer activated.' : 'Customer deactivated.')));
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
      body: StreamBuilder<List<CustomerModel>>(
        stream: _service.watchCustomers(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error loading customers: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final customers = snapshot.data ?? [];

          final activeCount = customers.where((c) => c.isActive).length;
          final inactiveCount = customers.length - activeCount;

          final filteredCustomers = _filterCustomers(customers);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Customer Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Text('Manage your business customers.', style: TextStyle(color: Colors.grey.shade600)),
                    const SizedBox(height: 18),

                    // Summary cards
                    Row(children: [_summaryCard('Total Customers', customers.length, Icons.people_outline, Colors.blue), _summaryCard('Active', activeCount, Icons.check_circle_outline, Colors.green), _summaryCard('Inactive', inactiveCount, Icons.pause_circle_outline, Colors.orange)]),

                    const SizedBox(height: 18),

                    // Search and Add Customer
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Search customer...',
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
                        ElevatedButton.icon(onPressed: () => _openCustomerForm(), icon: const Icon(Icons.add), label: const Text('Add Customer')),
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

              // Customer list
              Expanded(
                child: filteredCustomers.isEmpty
                    ? Center(
                        child: Text(customers.isEmpty ? 'No customers added yet.' : 'No matching customers found.', style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredCustomers.length,
                        itemBuilder: (context, index) {
                          final customer = filteredCustomers[index];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: CircleAvatar(
                                backgroundColor: Colors.blue.shade50,
                                child: const Icon(Icons.person_outline, color: Colors.blue),
                              ),
                              title: Text(customer.customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Code: ${customer.customerCode}'),
                                    if (customer.phone?.isNotEmpty == true) Text('Phone: ${customer.phone}'),
                                    if (customer.contactPerson?.isNotEmpty == true) Text('Contact: ${customer.contactPerson}'),
                                    if (customer.city?.isNotEmpty == true) Text('City: ${customer.city}'),
                                    if (customer.gstNumber?.isNotEmpty == true) Text('GST: ${customer.gstNumber}'),
                                    const SizedBox(height: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                      decoration: BoxDecoration(color: customer.isActive ? Colors.green.shade50 : Colors.orange.shade50, borderRadius: BorderRadius.circular(20)),
                                      child: Text(
                                        customer.isActive ? 'Active' : 'Inactive',
                                        style: TextStyle(fontSize: 11, color: customer.isActive ? Colors.green.shade800 : Colors.orange.shade800, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _openCustomerForm(customer: customer);
                                  } else if (value == 'status') {
                                    _changeCustomerStatus(customer);
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(children: [Icon(Icons.edit, size: 19), SizedBox(width: 8), Text('Edit')]),
                                  ),
                                  PopupMenuItem(
                                    value: 'status',
                                    child: Row(children: [Icon(customer.isActive ? Icons.pause_circle_outline : Icons.check_circle_outline, size: 19), const SizedBox(width: 8), Text(customer.isActive ? 'Deactivate' : 'Activate')]),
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
// ADD / EDIT CUSTOMER DIALOG
// -----------------------------------------------------------------------------

class CustomerFormDialog extends StatefulWidget {
  final CustomerModel? customer;

  const CustomerFormDialog({super.key, this.customer});

  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _phoneController;
  late final TextEditingController _alternatePhoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _gstController;
  late final TextEditingController _billingAddressController;
  late final TextEditingController _deliveryAddressController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _pincodeController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();

    final customer = widget.customer;

    _codeController = TextEditingController(text: customer?.customerCode ?? '');
    _nameController = TextEditingController(text: customer?.customerName ?? '');
    _contactController = TextEditingController(text: customer?.contactPerson ?? '');
    _phoneController = TextEditingController(text: customer?.phone ?? '');
    _alternatePhoneController = TextEditingController(text: customer?.alternatePhone ?? '');
    _emailController = TextEditingController(text: customer?.email ?? '');
    _gstController = TextEditingController(text: customer?.gstNumber ?? '');
    _billingAddressController = TextEditingController(text: customer?.billingAddress ?? '');
    _deliveryAddressController = TextEditingController(text: customer?.deliveryAddress ?? '');
    _cityController = TextEditingController(text: customer?.city ?? '');
    _stateController = TextEditingController(text: customer?.state ?? '');
    _pincodeController = TextEditingController(text: customer?.pincode ?? '');
    _notesController = TextEditingController(text: customer?.notes ?? '');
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
    _billingAddressController.dispose();
    _deliveryAddressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _notesController.dispose();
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

  void _saveCustomer() {
    if (!_formKey.currentState!.validate()) return;

    final oldCustomer = widget.customer;
    final now = DateTime.now();

    final customer = CustomerModel(id: oldCustomer?.id ?? '', customerCode: _codeController.text.trim().toUpperCase(), customerName: _nameController.text.trim(), contactPerson: _contactController.text.trim(), phone: _phoneController.text.trim(), alternatePhone: _alternatePhoneController.text.trim(), email: _emailController.text.trim(), billingAddress: _billingAddressController.text.trim(), deliveryAddress: _deliveryAddressController.text.trim(), gstNumber: _gstController.text.trim().toUpperCase(), city: _cityController.text.trim(), state: _stateController.text.trim(), pincode: _pincodeController.text.trim(), notes: _notesController.text.trim(), isActive: oldCustomer?.isActive ?? true, createdAt: oldCustomer?.createdAt ?? now, updatedAt: now, createdBy: oldCustomer?.createdBy ?? '');

    Navigator.pop(context, customer);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.customer == null ? 'Add Customer' : 'Edit Customer'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field('Customer Code', _codeController, required: true),
                _field('Customer Name', _nameController, required: true),
                _field('Contact Person', _contactController),
                _field('Phone Number', _phoneController, keyboardType: TextInputType.phone),
                _field('Alternate Phone', _alternatePhoneController, keyboardType: TextInputType.phone),
                _field('Email', _emailController, keyboardType: TextInputType.emailAddress),
                _field('GST Number', _gstController),
                _field('Billing Address', _billingAddressController, maxLines: 2),
                _field('Delivery Address', _deliveryAddressController, maxLines: 2),
                _field('City', _cityController),
                _field('State', _stateController),
                _field('PIN Code', _pincodeController, keyboardType: TextInputType.number),
                _field('Notes', _notesController, maxLines: 3),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton.icon(onPressed: _saveCustomer, icon: const Icon(Icons.save), label: const Text('Save Customer')),
      ],
    );
  }
}
