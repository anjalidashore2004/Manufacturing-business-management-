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

  static const Color _primary = Color(0xFF2563EB);
  static const Color _background = Color(0xFFF5F7FB);
  static const Color _textColor = Color(0xFF253047);
  static const Color _mutedColor = Color(0xFF8993A5);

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
            product == null ? 'Product added successfully.' : 'Product updated successfully.',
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

  List<ProductModel> _filterProducts(List<ProductModel> products) {
    final search = _searchController.text.trim().toLowerCase();

    return products.where((product) {
      final matchesSearch = product.productName.toLowerCase().contains(search) || product.productCode.toLowerCase().contains(search) || (product.grade ?? '').toLowerCase().contains(search) || (product.description ?? '').toLowerCase().contains(search);

      final matchesMetal = _metalFilter == 'all' || product.metalType == _metalFilter;

      final matchesType = _typeFilter == 'all' || product.productType == _typeFilter;

      return matchesSearch && matchesMetal && matchesType;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: StreamBuilder<List<ProductModel>>(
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
            return const Center(child: CircularProgressIndicator());
          }

          final allProducts = snapshot.data ?? [];
          final products = _filterProducts(allProducts);

          final activeCount = allProducts.where((product) => product.isActive).length;
          final standardCount = allProducts.where((product) => product.productType == 'standard').length;
          final customizedCount = allProducts.where((product) => product.productType == 'customized').length;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // SUMMARY CARDS
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final columns = width >= 1050
                              ? 4
                              : width >= 600
                                  ? 2
                                  : 1;

                          final cardWidth = (width - ((columns - 1) * 12)) / columns;

                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: cardWidth,
                                child: _summaryCard(
                                  title: 'TOTAL PRODUCTS',
                                  value: allProducts.length.toString(),
                                  icon: Icons.inventory_2_outlined,
                                  color: _primary,
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _summaryCard(
                                  title: 'ACTIVE LISTINGS',
                                  value: activeCount.toString(),
                                  icon: Icons.check_circle_outline,
                                  color: const Color(0xFF23966B),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _summaryCard(
                                  title: 'STANDARD PRODUCTS',
                                  value: standardCount.toString(),
                                  icon: Icons.category_outlined,
                                  color: const Color(0xFFB7791F),
                                ),
                              ),
                              SizedBox(
                                width: cardWidth,
                                child: _summaryCard(
                                  title: 'CUSTOMIZED PRODUCTS',
                                  value: customizedCount.toString(),
                                  icon: Icons.design_services_outlined,
                                  color: const Color(0xFF8B5CF6),
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      // SEARCH AND FILTERS
                      _buildToolbar(),

                      const SizedBox(height: 16),

                      // PRODUCT TABLE
                      _buildProductTable(products),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Text(
                            'Showing ${products.length} of ${allProducts.length} products',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _mutedColor,
                            ),
                          ),
                          const Spacer(),
                          if (_metalFilter != 'all' || _typeFilter != 'all' || _searchController.text.isNotEmpty)
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _metalFilter = 'all';
                                  _typeFilter = 'all';
                                });
                              },
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text('Clear filters'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE9EDF3)),
      ),
      child: Row(
        children: [
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w700,
                    color: _mutedColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: _textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 850;

        final search = TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search product name, SKU, grade or specification...',
            hintStyle: const TextStyle(fontSize: 13),
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close, size: 18),
                  ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: Color(0xFFE3E8EF)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: Color(0xFFE3E8EF)),
            ),
          ),
        );

        final metalDropdown = _filterDropdown(
          value: _metalFilter,
          hint: 'All Metals',
          items: const [
            DropdownMenuItem(value: 'all', child: Text('All Metals')),
            DropdownMenuItem(value: 'steel', child: Text('Steel')),
            DropdownMenuItem(value: 'aluminium', child: Text('Aluminium')),
          ],
          onChanged: (value) {
            setState(() => _metalFilter = value ?? 'all');
          },
        );

        final typeDropdown = _filterDropdown(
          value: _typeFilter,
          hint: 'All Types',
          items: const [
            DropdownMenuItem(value: 'all', child: Text('All Types')),
            DropdownMenuItem(value: 'standard', child: Text('Standard')),
            DropdownMenuItem(value: 'customized', child: Text('Customized')),
          ],
          onChanged: (value) {
            setState(() => _typeFilter = value ?? 'all');
          },
        );

        final addButton = FilledButton.icon(
          onPressed: () => _openProductForm(),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Product'),
          style: FilledButton.styleFrom(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: metalDropdown),
                  const SizedBox(width: 8),
                  Expanded(child: typeDropdown),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: addButton,
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(flex: 5, child: search),
            const SizedBox(width: 10),
            SizedBox(width: 145, child: metalDropdown),
            const SizedBox(width: 10),
            SizedBox(width: 140, child: typeDropdown),
            const SizedBox(width: 10),
            addButton,
          ],
        );
      },
    );
  }

  Widget _filterDropdown({
    required String value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: Color(0xFFE3E8EF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: Color(0xFFE3E8EF)),
        ),
      ),
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _buildProductTable(List<ProductModel> products) {
    if (products.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 65),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFE9EDF3)),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: Color(0xFFADB6C4),
            ),
            SizedBox(height: 12),
            Text(
              'No products found',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textColor,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Try changing your search or filters.',
              style: TextStyle(fontSize: 13, color: _mutedColor),
            ),
          ],
        ),
      );
    }

    return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFE5EAF1)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      const Color(0xFFF8FAFC),
                    ),
                    headingRowHeight: 48,
                    dataRowMinHeight: 72,
                    dataRowMaxHeight: 82,
                    horizontalMargin: 18,
                    columnSpacing: 16,
                    dividerThickness: 0.6,
                    headingTextStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF687386),
                      letterSpacing: 0.3,
                    ),
                    dataTextStyle: const TextStyle(
                      fontSize: 12,
                      color: _textColor,
                    ),
                    columns: const [
                      DataColumn(label: Text('PRODUCT NAME')),
                      DataColumn(label: Text('SKU / CODE')),
                      DataColumn(label: Text('CATEGORY')),
                      DataColumn(label: Text('BASE UNIT')),
                      DataColumn(label: Text('SPECIFICATIONS')),
                      DataColumn(label: Text('STATUS')),
                      DataColumn(label: Text('ACTIONS')),
                    ],
                    rows: products.map((product) {
                      return DataRow(
                        cells: [
                          DataCell(_productNameCell(product)),
                          DataCell(_codeCell(product.productCode)),
                          DataCell(_categoryCell(product)),
                          DataCell(_unitCell(product)),
                          DataCell(_specificationCell(product)),
                          DataCell(_statusCell(product.isActive)),
                          DataCell(_actionMenu(product)),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),
        ));
  }

  Widget _productNameCell(ProductModel product) {
    final isSteel = product.metalType == 'steel';

    return SizedBox(
      width: 205,
      child: Row(
        children: [
          Container(
            height: 37,
            width: 37,
            decoration: BoxDecoration(
              color: isSteel ? const Color(0xFFEAF1FF) : const Color(0xFFEAF8F4),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isSteel ? Icons.precision_manufacturing : Icons.layers_outlined,
              size: 19,
              color: isSteel ? const Color(0xFF4777C8) : const Color(0xFF269675),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.productType == 'standard' ? 'Standard product' : 'Customized product',
                  style: const TextStyle(
                    fontSize: 10,
                    color: _mutedColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _codeCell(String code) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FC),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        code,
        style: const TextStyle(
          fontSize: 11,
          color: Color(0xFF3766AE),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _categoryCell(ProductModel product) {
    final isSteel = product.metalType == 'steel';

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _smallTag(
          product.metalType.toUpperCase(),
          isSteel ? const Color(0xFFEAF1FF) : const Color(0xFFEAF8F4),
          isSteel ? const Color(0xFF3766AE) : const Color(0xFF218465),
        ),
        const SizedBox(height: 5),
        Text(
          product.productType == 'standard' ? 'Standard' : 'Customized',
          style: const TextStyle(fontSize: 10, color: _mutedColor),
        ),
      ],
    );
  }

  Widget _unitCell(ProductModel product) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.baseUnitCode,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${product.supportedUnitCodes.length} supported',
          style: const TextStyle(fontSize: 10, color: _mutedColor),
        ),
      ],
    );
  }

  Widget _specificationCell(ProductModel product) {
    final specifications = <String>[];

    if (product.grade != null && product.grade!.trim().isNotEmpty) {
      specifications.add(product.grade!.trim());
    }

    if (product.description != null && product.description!.trim().isNotEmpty) {
      specifications.add(product.description!.trim());
    }

    if (specifications.isEmpty) {
      return const Text(
        'Not specified',
        style: TextStyle(fontSize: 11, color: _mutedColor),
      );
    }

    return SizedBox(
      width: 190,
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: specifications.take(3).map((item) {
          return _smallTag(
            item,
            const Color(0xFFF1F3F6),
            const Color(0xFF667085),
          );
        }).toList(),
      ),
    );
  }

  Widget _statusCell(bool isActive) {
    return _smallTag(
      isActive ? 'ACTIVE' : 'INACTIVE',
      isActive ? const Color(0xFFE8F7EF) : const Color(0xFFFCEBEC),
      isActive ? const Color(0xFF21865A) : const Color(0xFFCA454B),
    );
  }

  Widget _smallTag(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }

  Widget _actionMenu(ProductModel product) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          constraints: const BoxConstraints(
            minWidth: 32,
            minHeight: 32,
          ),
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          tooltip: 'Edit product',
          onPressed: () => _openProductForm(product: product),
          icon: const Icon(Icons.edit_outlined, size: 17),
          style: IconButton.styleFrom(
            foregroundColor: const Color(0xFF65738A),
            backgroundColor: const Color(0xFFF6F8FB),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        PopupMenuButton<String>(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(
            minWidth: 32,
            minHeight: 32,
          ),
          iconSize: 18,
          tooltip: 'More actions',
          onSelected: (value) {
            if (value == 'status') {
              _changeProductStatus(product);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'status',
              child: Text(
                product.isActive ? 'Deactivate' : 'Activate',
              ),
            ),
          ],
        ),
      ],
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
