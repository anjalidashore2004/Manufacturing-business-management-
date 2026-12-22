import 'package:flutter/material.dart';

import '../models/raw_material_model.dart';
import '../models/measurement_unit.dart';
import '../services/raw_material_firebase_service.dart';
import 'product_management_screen.dart';

class ItemManagementScreen extends StatelessWidget {
  const ItemManagementScreen({super.key});

  static const Color primary = Color(0xFF2563EB);
  static const Color background = Color(0xFFF5F7FB);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'Item Management',
            style: TextStyle(
              color: Color(0xFF253047),
              fontWeight: FontWeight.w700,
            ),
          ),
          bottom: const TabBar(
            labelColor: primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: primary,
            tabs: [
              Tab(
                icon: Icon(Icons.inventory_2_outlined),
                text: 'Finished Products',
              ),
              Tab(
                icon: Icon(Icons.precision_manufacturing_outlined),
                text: 'Raw Materials',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ProductManagementScreen(),
            RawMaterialManagementTab(),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// RAW MATERIAL MANAGEMENT TAB
// --------------------------------------------------

class RawMaterialManagementTab extends StatefulWidget {
  const RawMaterialManagementTab({super.key});

  @override
  State<RawMaterialManagementTab> createState() => _RawMaterialManagementTabState();
}

class _RawMaterialManagementTabState extends State<RawMaterialManagementTab> {
  final RawMaterialFirebaseService _service = RawMaterialFirebaseService.instance;

  final TextEditingController _searchController = TextEditingController();

  String _metalFilter = 'all';

  static const Color primary = Color(0xFF2563EB);
  static const Color textColor = Color(0xFF253047);
  static const Color mutedColor = Color(0xFF8993A5);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RawMaterialModel> _filterMaterials(
    List<RawMaterialModel> materials,
  ) {
    final search = _searchController.text.trim().toLowerCase();

    return materials.where((material) {
      final matchesSearch = material.materialName.toLowerCase().contains(search) || material.materialCode.toLowerCase().contains(search) || (material.grade ?? '').toLowerCase().contains(search) || (material.materialForm ?? '').toLowerCase().contains(search) || (material.specification ?? '').toLowerCase().contains(search);

      final matchesMetal = _metalFilter == 'all' || material.metalType == _metalFilter;

      return matchesSearch && matchesMetal;
    }).toList();
  }

  Future<void> _openMaterialForm({
    RawMaterialModel? material,
  }) async {
    final result = await showDialog<RawMaterialModel>(
      context: context,
      builder: (_) => RawMaterialFormDialog(material: material),
    );

    if (result == null || !mounted) return;

    try {
      if (material == null) {
        await _service.addRawMaterial(result);
      } else {
        await _service.updateRawMaterial(result);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            material == null ? 'Raw material added successfully.' : 'Raw material updated successfully.',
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

  Future<void> _changeStatus(RawMaterialModel material) async {
    final newStatus = !material.isActive;

    try {
      await _service.setRawMaterialActive(
        materialId: material.id,
        isActive: newStatus,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus ? 'Raw material activated.' : 'Raw material deactivated.',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: StreamBuilder<List<RawMaterialModel>>(
        stream: _service.watchRawMaterials(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load raw materials.\n${snapshot.error}',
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

          final allMaterials = snapshot.data ?? [];
          final materials = _filterMaterials(allMaterials);
          final activeCount = allMaterials.where((item) => item.isActive).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () => _openMaterialForm(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Raw Material'),
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 700 ? 2 : 1;
                    final cardWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: _summaryCard(
                            'TOTAL RAW MATERIALS',
                            allMaterials.length.toString(),
                            Icons.category_outlined,
                            primary,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: _summaryCard(
                            'ACTIVE MATERIALS',
                            activeCount.toString(),
                            Icons.check_circle_outline,
                            const Color(0xFF23966B),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final search = TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search material name, code, grade...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                              ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    );

                    final metalDropdown = DropdownButtonFormField<String>(
                      initialValue: _metalFilter,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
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
                        DropdownMenuItem(
                          value: 'other',
                          child: Text('Other'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _metalFilter = value ?? 'all');
                      },
                    );

                    if (constraints.maxWidth < 600) {
                      return Column(
                        children: [
                          search,
                          const SizedBox(height: 10),
                          metalDropdown,
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(flex: 3, child: search),
                        const SizedBox(width: 12),
                        SizedBox(width: 180, child: metalDropdown),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),
                if (materials.isEmpty) _emptyState() else _materialList(materials),
                const SizedBox(height: 12),
                Text(
                  'Showing ${materials.length} of ${allMaterials.length} raw materials',
                  style: const TextStyle(
                    fontSize: 12,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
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
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 13),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: mutedColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 55),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE9EDF3)),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.inventory_outlined,
            size: 45,
            color: Color(0xFFADB6C4),
          ),
          SizedBox(height: 12),
          Text(
            'No raw materials found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Add a raw material or change your search.',
            style: TextStyle(fontSize: 13, color: mutedColor),
          ),
        ],
      ),
    );
  }

  Widget _materialList(List<RawMaterialModel> materials) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE9EDF3)),
      ),
      child: Column(
        children: materials.map((material) {
          return Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFEAF1FF),
                  child: Icon(
                    Icons.layers_outlined,
                    color: primary,
                  ),
                ),
                title: Text(
                  material.materialName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    children: [
                      _tag(material.materialCode),
                      _tag(material.metalType.toUpperCase()),
                      _tag('Unit: ${material.baseUnitCode}'),
                      if (material.grade?.isNotEmpty == true) _tag(material.grade!),
                      _tag(
                        material.isActive ? 'ACTIVE' : 'INACTIVE',
                        active: material.isActive,
                      ),
                    ],
                  ),
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openMaterialForm(material: material);
                    } else if (value == 'status') {
                      _changeStatus(material);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    PopupMenuItem(
                      value: 'status',
                      child: Text(
                        material.isActive ? 'Deactivate' : 'Activate',
                      ),
                    ),
                  ],
                ),
              ),
              if (material != materials.last) const Divider(height: 1),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _tag(String label, {bool? active}) {
    final color = active == null
        ? const Color(0xFFF0F4FC)
        : active
            ? const Color(0xFFE8F7EF)
            : const Color(0xFFFCEBEC);

    final foreground = active == null
        ? const Color(0xFF3766AE)
        : active
            ? const Color(0xFF21865A)
            : const Color(0xFFCA454B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

// --------------------------------------------------
// ADD / EDIT RAW MATERIAL FORM
// --------------------------------------------------

class RawMaterialFormDialog extends StatefulWidget {
  final RawMaterialModel? material;

  const RawMaterialFormDialog({
    super.key,
    this.material,
  });

  @override
  State<RawMaterialFormDialog> createState() => _RawMaterialFormDialogState();
}

class _RawMaterialFormDialogState extends State<RawMaterialFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _gradeController;
  late final TextEditingController _formController;
  late final TextEditingController _specificationController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _reorderController;
  late final TextEditingController _supplierIdController;
  late final TextEditingController _supplierNameController;

  String _metalType = 'steel';
  String _baseUnitCode = 'KG';

  final Set<String> _supportedUnits = {'KG'};

  bool get isEditing => widget.material != null;

  @override
  void initState() {
    super.initState();

    final material = widget.material;

    _codeController = TextEditingController(text: material?.materialCode ?? '');
    _nameController = TextEditingController(text: material?.materialName ?? '');
    _gradeController = TextEditingController(text: material?.grade ?? '');
    _formController = TextEditingController(text: material?.materialForm ?? '');
    _specificationController = TextEditingController(text: material?.specification ?? '');
    _descriptionController = TextEditingController(text: material?.description ?? '');
    _reorderController = TextEditingController(
      text: material?.reorderLevel.toString() ?? '0',
    );
    _supplierIdController = TextEditingController(text: material?.preferredSupplierId ?? '');
    _supplierNameController = TextEditingController(text: material?.preferredSupplierName ?? '');

    if (material != null) {
      _metalType = material.metalType;
      _baseUnitCode = material.baseUnitCode;

      _supportedUnits
        ..clear()
        ..addAll(material.supportedUnitCodes);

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
    _formController.dispose();
    _specificationController.dispose();
    _descriptionController.dispose();
    _reorderController.dispose();
    _supplierIdController.dispose();
    _supplierNameController.dispose();
    super.dispose();
  }

  void _saveMaterial() {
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
    final oldMaterial = widget.material;

    final material = RawMaterialModel(
      id: oldMaterial?.id ?? '',
      materialCode: _codeController.text.trim().toUpperCase(),
      materialName: _nameController.text.trim(),
      metalType: _metalType,
      grade: _optionalValue(_gradeController.text),
      materialForm: _optionalValue(_formController.text),
      specification: _optionalValue(_specificationController.text),
      description: _optionalValue(_descriptionController.text),
      baseUnitCode: _baseUnitCode,
      supportedUnitCodes: _supportedUnits.toList(),
      reorderLevel: double.parse(_reorderController.text.trim()),
      preferredSupplierId: _optionalValue(_supplierIdController.text),
      preferredSupplierName: _optionalValue(_supplierNameController.text),
      isActive: oldMaterial?.isActive ?? true,
      createdAt: oldMaterial?.createdAt ?? now,
      updatedAt: now,
      createdBy: oldMaterial?.createdBy ?? '',
    );

    Navigator.of(context).pop(material);
  }

  String? _optionalValue(String value) {
    return value.trim().isEmpty ? null : value.trim();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEditing ? 'Edit Raw Material' : 'Add Raw Material'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _textField(
                  _codeController,
                  'Material Code *',
                  hint: 'Example: RM-001',
                ),
                _textField(
                  _nameController,
                  'Material Name *',
                ),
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
                    DropdownMenuItem(
                      value: 'other',
                      child: Text('Other'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _metalType = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                _textField(_gradeController, 'Grade'),
                _textField(
                  _formController,
                  'Material Form',
                  hint: 'Example: Sheet, Coil, Rod, Pipe, Bar',
                ),
                _textField(
                  _specificationController,
                  'Specification',
                ),
                _textField(
                  _descriptionController,
                  'Description',
                  maxLines: 2,
                ),
                _textField(
                  _reorderController,
                  'Reorder Level *',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final number = double.tryParse(value ?? '');
                    if (number == null || !number.isFinite || number < 0) {
                      return 'Enter a valid non-negative number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 14),
                _textField(
                  _supplierIdController,
                  'Preferred Supplier ID',
                ),
                _textField(
                  _supplierNameController,
                  'Preferred Supplier Name',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Unit selection does not automatically define conversions. '
                  'Material-specific conversion rules can be added with inventory management.',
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
          onPressed: _saveMaterial,
          child: Text(isEditing ? 'Update' : 'Save Material'),
        ),
      ],
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textCapitalization: label.contains('Code') ? TextCapitalization.characters : TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: validator ??
            (value) {
              if (label.endsWith('*') && (value == null || value.trim().isEmpty)) {
                return 'This field is required';
              }
              return null;
            },
      ),
    );
  }
}
