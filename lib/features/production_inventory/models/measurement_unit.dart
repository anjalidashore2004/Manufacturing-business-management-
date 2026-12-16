enum MeasurementCategory {
  weight,
  quantity,
  length,
  area,
}

class MeasurementUnit {
  final String code;
  final String name;
  final String symbol;
  final MeasurementCategory category;

  ///Conversion factor to the category's base unit.
  ///Weight: kg
  /// Quantity: piece
  /// Length: mm
  /// Area: m²
  final double conversionFactorToBase;

  const MeasurementUnit({
    required this.code,
    required this.name,
    required this.symbol,
    required this.category,
    required this.conversionFactorToBase,
  });

  double convertTo(
    double value,
    MeasurementUnit targetUnit,
  ) {
    if (category != targetUnit.category) {
      throw ArgumentError(
        'Cannot convert ${category.name} to '
        '${targetUnit.category.name}.',
      );
    }

    final baseValue = value * conversionFactorToBase;

    return baseValue / targetUnit.conversionFactorToBase;
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'symbol': symbol,
      'category': category.name,
      'conversionFactorToBase': conversionFactorToBase,
    };
  }
}

class MeasurementUnits {
  MeasurementUnits._();

  // WEIGHT
  static const gram = MeasurementUnit(
    code: 'G',
    name: 'Gram',
    symbol: 'g',
    category: MeasurementCategory.weight,
    conversionFactorToBase: 0.001,
  );

  static const kilogram = MeasurementUnit(
    code: 'KG',
    name: 'Kilogram',
    symbol: 'kg',
    category: MeasurementCategory.weight,
    conversionFactorToBase: 1,
  );

  static const tonne = MeasurementUnit(
    code: 'TON',
    name: 'Tonne',
    symbol: 'ton',
    category: MeasurementCategory.weight,
    conversionFactorToBase: 1000,
  );

  // QUANTITY
  static const piece = MeasurementUnit(
    code: 'PCS',
    name: 'Piece',
    symbol: 'pcs',
    category: MeasurementCategory.quantity,
    conversionFactorToBase: 1,
  );

  static const unit = MeasurementUnit(
    code: 'UNIT',
    name: 'Unit',
    symbol: 'unit',
    category: MeasurementCategory.quantity,
    conversionFactorToBase: 1,
  );

  // LENGTH
  static const millimetre = MeasurementUnit(
    code: 'MM',
    name: 'Millimetre',
    symbol: 'mm',
    category: MeasurementCategory.length,
    conversionFactorToBase: 1,
  );

  static const centimetre = MeasurementUnit(
    code: 'CM',
    name: 'Centimetre',
    symbol: 'cm',
    category: MeasurementCategory.length,
    conversionFactorToBase: 10,
  );

  static const metre = MeasurementUnit(
    code: 'M',
    name: 'Metre',
    symbol: 'm',
    category: MeasurementCategory.length,
    conversionFactorToBase: 1000,
  );

  // AREA
  static const squareMetre = MeasurementUnit(
    code: 'M2',
    name: 'Square Metre',
    symbol: 'm²',
    category: MeasurementCategory.area,
    conversionFactorToBase: 1,
  );

  static const List<MeasurementUnit> all = [
    gram,
    kilogram,
    tonne,
    piece,
    unit,
    millimetre,
    centimetre,
    metre,
    squareMetre,
  ];

  static List<MeasurementUnit> byCategory(
    MeasurementCategory category,
  ) {
    return all.where((unit) => unit.category == category).toList();
  }

  static MeasurementUnit? findByCode(String code) {
    for (final unit in all) {
      if (unit.code == code) {
        return unit;
      }
    }

    return null;
  }
}
