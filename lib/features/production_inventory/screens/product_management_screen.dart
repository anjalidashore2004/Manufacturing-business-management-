import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../models/measurement_unit.dart';
import '../services/product_firebase_service.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final ProductFirebaseService _service = ProductFirebaseService.instance;

  final TextEditingController _searchController = TextEditingController();

  String _metalFilter = 'all';
  String _typeFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openProductForm({ProductModel? product}) async {
    final result = await showDialog<ProductModel>(
      context: context,
      builder: (_) => ProductFormDialog(product: product),
    );

    if (result == null || !mounted) return;

    try {
      if (product == null) {
        await _service.addProduct(result);
      } else {
        await _service.updateProduct(result);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            product == null ? 'Product added  successfully.' : 'Product updated successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _changeProductStatus(ProductModel product) async {
    final newStatus = !product.isActive;

    try {
      await _service.setProductActive(
        productId: product.id,
        isActive: newStatus,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus ? 'Product activated.' : 'Product deactivated.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  List<ProductModel> _filterProducts(
    List<ProductModel> products,
  ) {
    final search = _searchController.text.trim().toLowerCase();

    return products.where((product) {
      final matchesSearch = product.productName.toLowerCase().contains(search) || product.productCode.toLowerCase().contains(search) || (product.grade ?? '').toLowerCase().contains(search);

      final matchesMetal = _metalFilter == 'all' || product.metalType == _metalFilter;

      final matchesType = _typeFilter == 'all' || product.productType == _typeFilter;

      return matchesSearch && matchesMetal && matchesType;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Management'),
        actions: [
          IconButton(
            tooltip: 'Add Product',
            onPressed: () => _openProductForm(),
            icon: const Icon(Icons.add),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search product name, code or grade',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _metalFilter,
                        decoration: const InputDecoration(
                          labelText: 'Metal',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('All Metals'),
                          ),
                          DropdownMenuItem(
                            value: 'steel',
                            child: Text('Steel'),
                          ),
                          DropdownMenuItem(
                            value: 'aluminium',
                            child: Text('Aluminium'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _metalFilter = value ?? 'all';
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _typeFilter,
                        decoration: const InputDecoration(
                          labelText: 'Product Type',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('All Types'),
                          ),
                          DropdownMenuItem(
                            value: 'standard',
                            child: Text('Standard'),
                          ),
                          DropdownMenuItem(
                            value: 'customized',
                            child: Text('Customized'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _typeFilter = value ?? 'all';
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<List<ProductModel>>(
              stream: _service.watchProducts(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Unable to load products.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final products = _filterProducts(
                  snapshot.data ?? [],
                );

                if (products.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 56,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No products found',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text('Add a product to get started.'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    24,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          child: Icon(
                            product.metalType == 'steel' ? Icons.precision_manufacturing : Icons.layers,
                          ),
                        ),
                        title: Text(
                          product.productName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Code: ${product.productCode}'),
                              Text(
                                '${product.metalType.toUpperCase()} • '
                                '${product.productType.toUpperCase()}',
                              ),
                              Text(
                                'Unit: ${product.baseUnitCode}'
                                '${product.grade == null || product.grade!.isEmpty ? '' : ' • ${product.grade}'}',
                              ),
                              const SizedBox(height: 5),
                              Text(
                                product.isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                  color: product.isActive ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _openProductForm(product: product);
                            } else if (value == 'status') {
                              _changeProductStatus(product);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit Product'),
                            ),
                            PopupMenuItem(
                              value: 'status',
                              child: Text(
                                product.isActive ? 'Deactivate' : 'Activate',
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
    );
  }
}

// --------------------------------------------------
// ADD / EDIT PRODUCT FORM
// --------------------------------------------------

class ProductFormDialog extends StatefulWidget {
  final ProductModel? product;

  const ProductFormDialog({
    super.key,
    this.product,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _gradeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _customerIdController;
  late final TextEditingController _customerNameController;

  String _metalType = 'steel';
  String _productType = 'standard';
  String _baseUnitCode = 'PCS';

  final Set<String> _supportedUnits = {'PCS'};

  bool get isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    _codeController = TextEditingController(
      text: product?.productCode ?? '',
    );
    _nameController = TextEditingController(
      text: product?.productName ?? '',
    );
    _gradeController = TextEditingController(
      text: product?.grade ?? '',
    );
    _descriptionController = TextEditingController(
      text: product?.description ?? '',
    );
    _customerIdController = TextEditingController(
      text: product?.customerId ?? '',
    );
    _customerNameController = TextEditingController(
      text: product?.customerName ?? '',
    );

    if (product != null) {
      _metalType = product.metalType;
      _productType = product.productType;
      _baseUnitCode = product.baseUnitCode;

      _supportedUnits
        ..clear()
        ..addAll(product.supportedUnitCodes);

      if (_supportedUnits.isEmpty) {
        _supportedUnits.add(_baseUnitCode);
      }
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _gradeController.dispose();
    _descriptionController.dispose();
    _customerIdController.dispose();
    _customerNameController.dispose();
    super.dispose();
  }

  void _saveProduct() {
    if (!_formKey.currentState!.validate()) return;

    if (!_supportedUnits.contains(_baseUnitCode)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select the base unit as a supported unit.'),
        ),
      );
      return;
    }

    final now = DateTime.now();
    final oldProduct = widget.product;

    final product = ProductModel(
      id: oldProduct?.id ?? '',
      productCode: _codeController.text.trim().toUpperCase(),
      productName: _nameController.text.trim(),
      metalType: _metalType,
      productType: _productType,
      grade: _gradeController.text.trim().isEmpty ? null : _gradeController.text.trim(),
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      baseUnitCode: _baseUnitCode,
      supportedUnitCodes: _supportedUnits.toList(),
      customerId: _productType == 'customized' ? _customerIdController.text.trim() : null,
      customerName: _productType == 'customized' ? _customerNameController.text.trim() : null,
      isActive: oldProduct?.isActive ?? true,
      createdAt: oldProduct?.createdAt ?? now,
      updatedAt: now,
      createdBy: oldProduct?.createdBy ?? FirebaseAuth.instance.currentUser?.uid ?? '',
    );

    Navigator.of(context).pop(product);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEditing ? 'Edit Product' : 'Add Product'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Product Code *',
                    hintText: 'Example: OSS-001',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter product code';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter product name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _metalType,
                  decoration: const InputDecoration(
                    labelText: 'Metal Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'steel',
                      child: Text('Steel'),
                    ),
                    DropdownMenuItem(
                      value: 'aluminium',
                      child: Text('Aluminium'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _metalType = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _productType,
                  decoration: const InputDecoration(
                    labelText: 'Product Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'standard',
                      child: Text('Standard Product'),
                    ),
                    DropdownMenuItem(
                      value: 'customized',
                      child: Text('Customized Product'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _productType = value);
                    }
                  },
                ),
                if (_productType == 'customized') ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _customerIdController,
                    decoration: const InputDecoration(
                      labelText: 'Customer ID *',
                      helperText: 'Use the existing Firestore customer ID.',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (_productType == 'customized' && (value == null || value.trim().isEmpty)) {
                        return 'Enter customer ID';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _customerNameController,
                    decoration: const InputDecoration(
                      labelText: 'Customer Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _gradeController,
                  decoration: const InputDecoration(
                    labelText: 'Grade (Optional)',
                    hintText: 'Example: SS304',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description / Specifications',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: _baseUnitCode,
                  decoration: const InputDecoration(
                    labelText: 'Base Measurement Unit',
                    border: OutlineInputBorder(),
                  ),
                  items: MeasurementUnits.all.map((unit) {
                    return DropdownMenuItem(
                      value: unit.code,
                      child: Text('${unit.name} (${unit.symbol})'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _baseUnitCode = value;
                      _supportedUnits.add(value);
                    });
                  },
                ),
                const SizedBox(height: 14),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Other Supported Units',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: MeasurementUnits.all.map((unit) {
                    final selected = _supportedUnits.contains(unit.code);

                    return FilterChip(
                      label: Text(unit.code),
                      selected: selected,
                      onSelected: (value) {
                        setState(() {
                          if (value) {
                            _supportedUnits.add(unit.code);
                          } else if (unit.code != _baseUnitCode) {
                            _supportedUnits.remove(unit.code);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Note: Selecting multiple units does not automatically '
                  'define conversions between pieces and weight. '
                  'Product-specific conversion rules will be added '
                  'with inventory management.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saveProduct,
          child: Text(isEditing ? 'Update' : 'Save Product'),
        ),
      ],
    );
  }
}
