enum VehicleType {
  car('Car'),
  suv('SUV'),
  motorbike('Motorbike'),
  scooter('Scooter'),
  ev('EV');

  const VehicleType(this.label);
  final String label;
}

enum FuelType {
  octane('Octane'),
  petrol('Petrol'),
  diesel('Diesel'),
  cng('CNG'),
  lpg('LPG'),
  ev('EV Charging');

  const FuelType(this.label);
  final String label;

  String get displayName => label;
}

class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.nickname,
    this.plateNumber,
    this.fuelType,
    this.startingOdometer = 0,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.synced,
    this.isDeleted = false,
  });

  final String id;
  final String userId;
  final VehicleType type;
  final String nickname;
  final String? plateNumber;
  final FuelType? fuelType;
  final int startingOdometer;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;
  final bool isDeleted;

  VehicleModel copyWith({
    String? id,
    String? userId,
    VehicleType? type,
    String? nickname,
    String? plateNumber,
    FuelType? fuelType,
    int? startingOdometer,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
    bool? isDeleted,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      nickname: nickname ?? this.nickname,
      plateNumber: plateNumber ?? this.plateNumber,
      fuelType: fuelType ?? this.fuelType,
      startingOdometer: startingOdometer ?? this.startingOdometer,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}

enum SyncStatus {
  pending(0),
  synced(1),
  failed(2);

  const SyncStatus(this.value);
  final int value;
}