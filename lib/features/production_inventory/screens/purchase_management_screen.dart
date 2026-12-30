import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/purchase_model.dart';
import '../models/supplier_model.dart';
import '../models/raw_material_model.dart';
import '../services/purchase_firebase_service.dart';
import '../services/supplier_firebase_service.dart';
import '../services/raw_material_firebase_service.dart';

class PurchaseManagementScreen extends StatefulWidget {
  const PurchaseManagementScreen({super.key});

  @override
  State<PurchaseManagementScreen> createState() => _PurchaseManagementScreenState();
}

class _PurchaseManagementScreenState extends State<PurchaseManagementScreen> {
  final _purchaseService = PurchaseFirebaseService.instance;
  final _supplierService = SupplierFirebaseService.instance;
  final _materialService = RawMaterialFirebaseService.instance;

  final TextEditingController _searchController = TextEditingController();

  String _selectedStatus = 'all';
  late Future<bool> _adminFuture;

  @override
  void initState() {
    super.initState();
    _adminFuture = _checkAdmin();
  }

  Future<bool> _checkAdmin() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return false;

    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    return doc.data()?['role']?.toString().toLowerCase() == 'admin';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createPurchase(List<SupplierModel> suppliers, List<RawMaterialModel> materials) async {
    final result = await showDialog<PurchaseModel>(
      context: context,
      builder: (_) => _PurchaseFormDialog(suppliers: suppliers, materials: materials),
    );

    if (result == null) return;

    try {
      await _purchaseService.addPurchase(result);
      _showMessage('Purchase created successfully.');
    } catch (e) {
      _showMessage('Failed to create purchase: $e');
    }
  }

  Future<void> _submitPurchase(String id) async {
    try {
      await _purchaseService.submitForApproval(id);
      _showMessage('Purchase submitted for approval.');
    } catch (e) {
      _showMessage('Error: $e');
    }
  }

  Future<void> _approvePurchase(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Purchase'),
        content: const Text('Are you sure you want to approve this purchase?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Approve')),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _purchaseService.approvePurchase(id);
      _showMessage('Purchase approved successfully.');
    } catch (e) {
      _showMessage('Approval failed: $e');
    }
  }

  Future<void> _cancelPurchase(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Purchase'),
        content: const Text('Are you sure you want to cancel this purchase?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Purchase'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _purchaseService.cancelPurchase(id);
      _showMessage('Purchase cancelled.');
    } catch (e) {
      _showMessage('Error: $e');
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
      case 'received':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'partially_received':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _statusLabel(String status) {
    return status.replaceAll('_', ' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SupplierModel>>(
      stream: _supplierService.watchSuppliers(activeOnly: true),
      builder: (context, supplierSnapshot) {
        return StreamBuilder<List<RawMaterialModel>>(
          stream: _materialService.watchRawMaterials(activeOnly: true),
          builder: (context, materialSnapshot) {
            final suppliers = supplierSnapshot.data ?? [];
            final materials = materialSnapshot.data ?? [];

            return Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Purchase Management', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                        ),
                        ElevatedButton.icon(onPressed: supplierSnapshot.hasData && materialSnapshot.hasData && suppliers.isNotEmpty && materials.isNotEmpty ? () => _createPurchase(suppliers, materials) : null, icon: const Icon(Icons.add), label: const Text('New Purchase')),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Search
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search purchase or supplier...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),

                    const SizedBox(height: 12),

                    // Status filter
                    DropdownButtonFormField<String>(
                      value: _selectedStatus,
                      decoration: const InputDecoration(labelText: 'Filter by Status', border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('All Purchases')),
                        DropdownMenuItem(value: 'draft', child: Text('Draft')),
                        DropdownMenuItem(value: 'pending', child: Text('Pending Approval')),
                        DropdownMenuItem(value: 'approved', child: Text('Approved')),
                        DropdownMenuItem(value: 'partially_received', child: Text('Partially Received')),
                        DropdownMenuItem(value: 'received', child: Text('Received')),
                        DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedStatus = value ?? 'all';
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    Expanded(
                      child: StreamBuilder<List<PurchaseModel>>(
                        stream: _purchaseService.watchPurchases(status: _selectedStatus == 'all' ? null : _selectedStatus),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Center(child: Text('Error loading purchases:\n${snapshot.error}', textAlign: TextAlign.center));
                          }

                          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          final search = _searchController.text.toLowerCase();

                          final purchases = (snapshot.data ?? []).where((purchase) {
                            return purchase.purchaseNumber.toLowerCase().contains(search) || purchase.supplierName.toLowerCase().contains(search);
                          }).toList();

                          if (purchases.isEmpty) {
                            return const Center(child: Text('No purchases found.'));
                          }

                          return FutureBuilder<bool>(
                            future: _adminFuture,
                            builder: (context, adminSnapshot) {
                              final isAdmin = adminSnapshot.data ?? false;

                              return ListView.builder(
                                itemCount: purchases.length,
                                itemBuilder: (context, index) {
                                  final purchase = purchases[index];

                                  return _buildPurchaseCard(purchase, isAdmin);
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPurchaseCard(PurchaseModel purchase, bool isAdmin) {
    final statusColor = _statusColor(purchase.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(purchase.purchaseNumber, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    _statusLabel(purchase.status),
                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text('Supplier: ${purchase.supplierName}', style: const TextStyle(fontSize: 14)),

            const SizedBox(height: 5),

            Text('Purchase Date: ${_formatDate(purchase.purchaseDate)}'),

            const SizedBox(height: 5),

            Text('Items: ${purchase.items.length}'),

            const SizedBox(height: 5),

            Text('Total Amount: ₹${purchase.grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),

            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (purchase.status == 'draft') OutlinedButton.icon(onPressed: () => _submitPurchase(purchase.id), icon: const Icon(Icons.send, size: 16), label: const Text('Submit')),

                if (purchase.status == 'pending' && isAdmin) ElevatedButton.icon(onPressed: () => _approvePurchase(purchase.id), icon: const Icon(Icons.check, size: 16), label: const Text('Approve')),

                if (['draft', 'pending', 'approved'].contains(purchase.status)) OutlinedButton.icon(onPressed: () => _cancelPurchase(purchase.id), icon: const Icon(Icons.cancel_outlined, size: 16), label: const Text('Cancel')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------
// NEW PURCHASE FORM
// ------------------------------------------------------

class _PurchaseFormDialog extends StatefulWidget {
  final List<SupplierModel> suppliers;
  final List<RawMaterialModel> materials;

  const _PurchaseFormDialog({required this.suppliers, required this.materials});

  @override
  State<_PurchaseFormDialog> createState() => _PurchaseFormDialogState();
}

class _PurchaseFormDialogState extends State<_PurchaseFormDialog> {
  final _formKey = GlobalKey<FormState>();

  final _quantityController = TextEditingController();
  final _rateController = TextEditingController();
  final _gstController = TextEditingController(text: '18');
  final _notesController = TextEditingController();

  String? _supplierId;
  String? _materialId;

  final List<PurchaseItem> _items = [];

  double get _subtotal => _items.fold(0, (sum, item) => sum + item.amount);

  double get _totalGst => _items.fold(0, (sum, item) => sum + item.gstAmount);

  double get _grandTotal => _subtotal + _totalGst;

  @override
  void dispose() {
    _quantityController.dispose();
    _rateController.dispose();
    _gstController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addItem() {
    if (_materialId == null) {
      _showMessage('Please select a raw material.');
      return;
    }

    final quantity = double.tryParse(_quantityController.text.trim());

    final rate = double.tryParse(_rateController.text.trim());

    final gstRate = double.tryParse(_gstController.text.trim());

    if (quantity == null || quantity <= 0) {
      _showMessage('Enter a valid quantity.');
      return;
    }

    if (rate == null || rate < 0) {
      _showMessage('Enter a valid rate.');
      return;
    }

    if (gstRate == null || gstRate < 0 || gstRate > 100) {
      _showMessage('Enter a valid GST percentage.');
      return;
    }

    final material = widget.materials.firstWhere((item) => item.id == _materialId);

    final amount = quantity * rate;
    final gstAmount = amount * gstRate / 100;

    setState(() {
      _items.add(PurchaseItem(materialId: material.id, materialCode: material.materialCode, materialName: material.materialName, quantity: quantity, receivedQuantity: 0, unitCode: material.baseUnitCode, rate: rate, amount: amount, gstRate: gstRate, gstAmount: gstAmount));

      _materialId = null;
      _quantityController.clear();
      _rateController.clear();
      _gstController.text = '18';
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _savePurchase() {
    if (!_formKey.currentState!.validate()) return;

    if (_supplierId == null) {
      _showMessage('Please select a supplier.');
      return;
    }

    if (_items.isEmpty) {
      _showMessage('Please add at least one material.');
      return;
    }

    final supplier = widget.suppliers.firstWhere((item) => item.id == _supplierId);

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please login first.');
      return;
    }

    final purchase = PurchaseModel(id: '', purchaseNumber: '', supplierId: supplier.id, supplierName: supplier.supplierName, purchaseDate: DateTime.now(), items: List.from(_items), subtotal: _subtotal, discount: 0, additionalCharges: 0, totalGst: _totalGst, grandTotal: _grandTotal, status: 'draft', paymentStatus: 'unpaid', notes: _notesController.text.trim(), createdBy: user.uid);

    Navigator.pop(context, purchase);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Purchase'),
      content: SizedBox(
        width: 550,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Supplier
                DropdownButtonFormField<String>(
                  value: _supplierId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Select Supplier *', border: OutlineInputBorder()),
                  items: widget.suppliers.map((supplier) {
                    return DropdownMenuItem(value: supplier.id, child: Text(supplier.supplierName));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _supplierId = value;
                    });
                  },
                  validator: (value) => value == null ? 'Select supplier' : null,
                ),

                const SizedBox(height: 16),

                const Text('Add Raw Materials', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),

                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  value: _materialId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Select Raw Material', border: OutlineInputBorder()),
                  items: widget.materials.map((material) {
                    return DropdownMenuItem(
                      value: material.id,
                      child: Text('${material.materialCode} - ${material.materialName}', overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _materialId = value;
                    });
                  },
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: _quantityController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Quantity', border: OutlineInputBorder()),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: _rateController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Rate per Unit (₹)', border: OutlineInputBorder()),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: _gstController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'GST (%)', border: OutlineInputBorder()),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(onPressed: _addItem, icon: const Icon(Icons.add), label: const Text('Add Material')),
                ),

                const Divider(height: 25),

                if (_items.isNotEmpty) ...[
                  const Text('Added Materials', style: TextStyle(fontWeight: FontWeight.bold)),

                  const SizedBox(height: 8),

                  ...List.generate(_items.length, (index) {
                    final item = _items[index];

                    return Card(
                      child: ListTile(
                        title: Text(item.materialName),
                        subtitle: Text(
                          '${item.quantity} ${item.unitCode} × '
                          '₹${item.rate.toStringAsFixed(2)}'
                          '\nGST: ${item.gstRate}% '
                          '(₹${item.gstAmount.toStringAsFixed(2)})',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              _items.removeAt(index);
                            });
                          },
                        ),
                      ),
                    );
                  }),

                  const Divider(),

                  _totalRow('Subtotal', _subtotal),
                  _totalRow('Total GST', _totalGst),

                  const Divider(),

                  _totalRow('Grand Total', _grandTotal, bold: true),

                  const SizedBox(height: 15),
                ],

                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes (Optional)', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ElevatedButton.icon(onPressed: _savePurchase, icon: const Icon(Icons.save), label: const Text('Save Purchase')),
      ],
    );
  }

  Widget _totalRow(String label, double amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal, fontSize: bold ? 17 : 14),
          ),
        ],
      ),
    );
  }
}
