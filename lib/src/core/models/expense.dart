import '../models/vehicle.dart';
import '../models/currency.dart';

enum ExpenseCategory {
  fuel('Fuel'),
  engineOil('Engine Oil'),
  servicing('Servicing'),
  tires('Tires'),
  brakes('Brakes'),
  battery('Battery'),
  washDetailing('Wash & Detailing'),
  spareParts('Spare Parts'),
  insuranceTax('Insurance/Tax/BRTA'),
  tollsParking('Tolls/Parking'),
  driverExpenses('Driver Expenses'),
  custom('Custom');

  const ExpenseCategory(this.label);
  final String label;

  String get displayName => label;
  int get value => index;
}

class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.category,
    this.fuelType,
    required this.amount,
    required this.currency,
    this.liters,
    this.pricePerLiter,
    this.odometer,
    required this.date,
    this.vendorName,
    this.notes,
    this.receiptImagePath,
    this.receiptImageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.synced,
    this.isDeleted = false,
    this.aiExtracted = false,
    this.aiConfidence,
  });

  final String id;
  final String userId;
  final String vehicleId;
  final ExpenseCategory category;
  final FuelType? fuelType;
  final double amount;
  final Currency currency;
  final double? liters;
  final double? pricePerLiter;
  final int? odometer;
  final DateTime date;
  final String? vendorName;
  final String? notes;
  final String? receiptImagePath;
  final String? receiptImageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;
  final bool isDeleted;
  final bool aiExtracted;
  final AIConfidence? aiConfidence;

  ExpenseModel copyWith({
    String? id,
    String? userId,
    String? vehicleId,
    ExpenseCategory? category,
    FuelType? fuelType,
    double? amount,
    Currency? currency,
    double? liters,
    double? pricePerLiter,
    int? odometer,
    DateTime? date,
    String? vendorName,
    String? notes,
    String? receiptImagePath,
    String? receiptImageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
    bool? isDeleted,
    bool? aiExtracted,
    AIConfidence? aiConfidence,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      vehicleId: vehicleId ?? this.vehicleId,
      category: category ?? this.category,
      fuelType: fuelType ?? this.fuelType,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      liters: liters ?? this.liters,
      pricePerLiter: pricePerLiter ?? this.pricePerLiter,
      odometer: odometer ?? this.odometer,
      date: date ?? this.date,
      vendorName: vendorName ?? this.vendorName,
      notes: notes ?? this.notes,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      receiptImageUrl: receiptImageUrl ?? this.receiptImageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      aiExtracted: aiExtracted ?? this.aiExtracted,
      aiConfidence: aiConfidence ?? this.aiConfidence,
    );
  }
}

enum AIConfidence { high, medium, low }

class AIReceiptData {
  const AIReceiptData({
    this.vendorName,
    this.date,
    this.category,
    this.fuelType,
    this.amount,
    this.currency,
    this.liters,
    this.pricePerLiter,
    this.confidence = AIConfidence.low,
  });

  final String? vendorName;
  final DateTime? date;
  final ExpenseCategory? category;
  final FuelType? fuelType;
  final double? amount;
  final Currency? currency;
  final double? liters;
  final double? pricePerLiter;
  final AIConfidence confidence;

  factory AIReceiptData.fromJson(Map<String, dynamic> json) {
    return AIReceiptData(
      vendorName: json['vendor_name'] as String?,
      date: json['date'] != null ? DateTime.parse(json['date'] as String) : null,
      category: json['category'] != null
          ? ExpenseCategory.values.firstWhere(
              (e) => e.name == json['category'],
              orElse: () => ExpenseCategory.fuel,
            )
          : null,
      fuelType: json['fuel_type'] != null
          ? FuelType.values.firstWhere(
              (e) => e.name == json['fuel_type'],
              orElse: () => FuelType.petrol,
            )
          : null,
      amount: (json['amount'] as num?)?.toDouble(),
      currency: json['currency'] != null
          ? Currency.fromCode(json['currency'] as String)
          : null,
      liters: (json['liters'] as num?)?.toDouble(),
      pricePerLiter: (json['price_per_liter'] as num?)?.toDouble(),
      confidence: json['confidence'] != null
          ? AIConfidence.values.firstWhere(
              (e) => e.name == json['confidence'],
              orElse: () => AIConfidence.low,
            )
          : AIConfidence.low,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vendor_name': vendorName,
      'date': date?.toIso8601String().split('T').first,
      'category': category?.name,
      'fuel_type': fuelType?.name,
      'amount': amount,
      'currency': currency?.code,
      'liters': liters,
      'price_per_liter': pricePerLiter,
      'confidence': confidence.name,
    };
  }
}