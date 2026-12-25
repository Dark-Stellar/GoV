import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';

// Import enums directly for Drift column definitions
import '../models/vehicle.dart' show VehicleType, FuelType, SyncStatus;
import '../models/expense.dart' show ExpenseCategory, AIConfidence;
import '../models/currency.dart' show Currency;

// Import model classes with prefixes to avoid collision with Drift-generated classes
import '../models/vehicle.dart' as vehicle_model;
import '../models/expense.dart' as expense_model;

part 'app_database.g.dart';

@DataClassName('VehicleData')
class Vehicles extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  IntColumn get type => intEnum<VehicleType>()();
  TextColumn get nickname => text()();
  TextColumn get plateNumber => text().nullable()();
  IntColumn get fuelType => intEnum<FuelType>().nullable()();
  IntColumn get startingOdometer => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get syncStatus => intEnum<SyncStatus>().withDefault(const Constant(1))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExpenseData')
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get vehicleId => text()();
  IntColumn get category => intEnum<ExpenseCategory>()();
  IntColumn get fuelType => intEnum<FuelType>().nullable()();
  RealColumn get amount => real()();
  IntColumn get currency => intEnum<Currency>()();
  RealColumn get liters => real().nullable()();
  RealColumn get pricePerLiter => real().nullable()();
  IntColumn get odometer => integer().nullable()();
  DateTimeColumn get date => dateTime()();
  TextColumn get vendorName => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get receiptImagePath => text().nullable()();
  TextColumn get receiptImageUrl => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get syncStatus => intEnum<SyncStatus>().withDefault(const Constant(1))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  BoolColumn get aiExtracted => boolean().withDefault(const Constant(false))();
  IntColumn get aiConfidence => intEnum<AIConfidence>().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class SyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get targetTable => text()();
  TextColumn get recordId => text()();
  TextColumn get operation => text().map(const SyncOperationConverter())();
  TextColumn get data => text().map(const JsonConverter())();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncOperationConverter extends TypeConverter<SyncOperation, String> {
  const SyncOperationConverter();

  @override
  SyncOperation fromSql(String fromDb) => SyncOperation.values.byName(fromDb);

  @override
  String toSql(SyncOperation value) => value.name;
}

enum SyncOperation { insert, update, delete }

@DriftDatabase(tables: [Vehicles, Expenses, Settings, SyncQueue])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'gov_database',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationDocumentsDirectory,
      ),
    );
  }

  @override
  int get schemaVersion => 1;

  // Vehicles
  Future<List<vehicle_model.VehicleModel>> getAllVehicles(String userId) async {
    final result = await (select(vehicles)
          ..where((v) => v.userId.equals(userId) & v.isDeleted.equals(false) & v.isArchived.equals(false))
          ..orderBy([(v) => OrderingTerm.asc(v.nickname)]))
        .get();
    return result.map(_toCoreVehicle).toList();
  }

  Future<vehicle_model.VehicleModel?> getVehicle(String id) async {
    final v = await (select(vehicles)..where((v) => v.id.equals(id))).getSingleOrNull();
    return v != null ? _toCoreVehicle(v) : null;
  }

  vehicle_model.VehicleModel _toCoreVehicle(VehicleData v) {
    return vehicle_model.VehicleModel(
      id: v.id,
      userId: v.userId,
      type: v.type,
      nickname: v.nickname,
      plateNumber: v.plateNumber,
      fuelType: v.fuelType,
      startingOdometer: v.startingOdometer,
      isArchived: v.isArchived,
      createdAt: v.createdAt,
      updatedAt: v.updatedAt,
      syncStatus: v.syncStatus,
      isDeleted: v.isDeleted,
    );
  }

  Future<void> insertVehicle(VehiclesCompanion vehicle) {
    return into(vehicles).insert(vehicle);
  }

  // Convenience method to create and insert a vehicle from individual parameters
  Future<void> createVehicle({
    required String id,
    required String userId,
    required VehicleType type,
    required String nickname,
    String? plateNumber,
    FuelType? fuelType,
    int startingOdometer = 0,
    bool isArchived = false,
    required DateTime createdAt,
    required DateTime updatedAt,
    SyncStatus syncStatus = SyncStatus.pending,
    bool isDeleted = false,
  }) {
    return into(vehicles).insert(VehiclesCompanion(
      id: Value(id),
      userId: Value(userId),
      type: Value(type),
      nickname: Value(nickname),
      plateNumber: Value(plateNumber),
      fuelType: Value(fuelType),
      startingOdometer: Value(startingOdometer),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncStatus: Value(syncStatus),
      isDeleted: Value(isDeleted),
    ));
  }

  Future<void> updateVehicle(VehiclesCompanion vehicle) {
    return update(vehicles).replace(vehicle);
  }

  Future<void> deleteVehicle(String id) {
    return (update(vehicles)..where((v) => v.id.equals(id))).write(VehiclesCompanion(
      isDeleted: const Value(true),
      syncStatus: const Value(SyncStatus.pending),
      updatedAt: Value(DateTime.now().toUtc()),
    ));
  }

  // Expenses
  Future<List<expense_model.ExpenseModel>> getExpenses(String userId, {String? vehicleId, DateTime? startDate, DateTime? endDate}) async {
    var query = select(expenses)..where((e) => e.userId.equals(userId) & e.isDeleted.equals(false));

    if (vehicleId != null) {
      query = query..where((e) => e.vehicleId.equals(vehicleId));
    }
    if (startDate != null) {
      query = query..where((e) => e.date.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query = query..where((e) => e.date.isSmallerOrEqualValue(endDate));
    }

    final result = await (query..orderBy([(e) => OrderingTerm.desc(e.date)])).get();
    return result.map(_toCoreExpense).toList();
  }

  expense_model.ExpenseModel _toCoreExpense(ExpenseData e) {
    return expense_model.ExpenseModel(
      id: e.id,
      userId: e.userId,
      vehicleId: e.vehicleId,
      category: e.category,
      fuelType: e.fuelType,
      amount: e.amount,
      currency: e.currency,
      liters: e.liters,
      pricePerLiter: e.pricePerLiter,
      odometer: e.odometer,
      date: e.date,
      vendorName: e.vendorName,
      notes: e.notes,
      receiptImagePath: e.receiptImagePath,
      receiptImageUrl: e.receiptImageUrl,
      createdAt: e.createdAt,
      updatedAt: e.updatedAt,
      syncStatus: e.syncStatus,
      isDeleted: e.isDeleted,
      aiExtracted: e.aiExtracted,
      aiConfidence: e.aiConfidence,
    );
  }

  // KPI Calculations
  Future<double> getTotalFuelExpense(String userId, String vehicleId, DateTime startDate, DateTime endDate) async {
    final query = select(expenses)..where((e) =>
      e.userId.equals(userId) &
      e.vehicleId.equals(vehicleId) &
      e.category.equals(ExpenseCategory.fuel.value) &
      e.isDeleted.equals(false) &
      e.date.isBiggerOrEqualValue(startDate) &
      e.date.isSmallerOrEqualValue(endDate)
    );
    final result = await query.get();
    double sum = 0.0;
    for (final e in result) {
      sum += e.amount;
    }
    return sum;
  }

  Future<double> getTotalMaintenanceExpense(String userId, String vehicleId, DateTime startDate, DateTime endDate) async {
    final query = select(expenses)..where((e) =>
      e.userId.equals(userId) &
      e.vehicleId.equals(vehicleId) &
      e.category.equals(ExpenseCategory.servicing.value) &
      e.isDeleted.equals(false) &
      e.date.isBiggerOrEqualValue(startDate) &
      e.date.isSmallerOrEqualValue(endDate)
    );
    final result = await query.get();
    double sum = 0.0;
    for (final e in result) {
      sum += e.amount;
    }
    return sum;
  }

  Future<double> getAverageFuelEconomy(String userId, String vehicleId) async {
    final query = select(expenses)..where((e) =>
      e.userId.equals(userId) &
      e.vehicleId.equals(vehicleId) &
      e.category.equals(ExpenseCategory.fuel.value) &
      e.isDeleted.equals(false) &
      e.liters.isNotNull() &
      e.liters.isBiggerThanValue(0)
    );
    final result = await query.get();
    if (result.isEmpty) return 0.0;

    // Calculate km per liter based on odometer differences
    final fuelExpenses = result.where((e) => e.odometer != null && e.liters != null).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (fuelExpenses.length < 2) return 0.0;

    double totalKm = 0;
    double totalLiters = 0;
    for (int i = 1; i < fuelExpenses.length; i++) {
      final prev = fuelExpenses[i - 1];
      final curr = fuelExpenses[i];
      if (prev.odometer != null && curr.odometer != null && prev.liters != null) {
        final km = curr.odometer! - prev.odometer!;
        if (km > 0) {
          totalKm += km;
          totalLiters += prev.liters!;
        }
      }
    }
    return totalLiters > 0 ? totalKm / totalLiters : 0.0;
  }

  Future<int> getTotalDistance(String userId, String vehicleId) async {
    final query = select(expenses)..where((e) =>
      e.userId.equals(userId) &
      e.vehicleId.equals(vehicleId) &
      e.isDeleted.equals(false) &
      e.odometer.isNotNull()
    )..orderBy([(e) => OrderingTerm.asc(e.date)]);

    final result = await query.get();
    if (result.length < 2) return 0;

    final minOdo = result.first.odometer ?? 0;
    final maxOdo = result.last.odometer ?? 0;
    return maxOdo - minOdo;
  }

  Future<void> insertExpense(ExpensesCompanion expense) {
    return into(expenses).insert(expense);
  }

  Future<void> updateExpense(ExpensesCompanion expense) {
    return update(expenses).replace(expense);
  }

  Future<void> deleteExpense(String id) {
    return (update(expenses)..where((e) => e.id.equals(id))).write(ExpensesCompanion(
      isDeleted: const Value(true),
      syncStatus: const Value(SyncStatus.pending),
      updatedAt: Value(DateTime.now().toUtc()),
    ));
  }

  // Settings
  Future<String?> getSetting(String key) {
    return (select(settings)..where((s) => s.key.equals(key))).getSingleOrNull().then((v) => v?.value);
  }

  Future<void> setSetting(String key, String value) {
    return into(settings).insertOnConflictUpdate(SettingsCompanion(key: Value(key), value: Value(value)));
  }

  // Sync Queue
  Future<void> addToSyncQueue(SyncQueueCompanion item) {
    return into(syncQueue).insert(item);
  }

  Future<List<SyncQueueData>> getPendingSyncItems() {
    return (select(syncQueue)..orderBy([(s) => OrderingTerm.asc(s.createdAt)])).get();
  }

  Future<void> removeFromSyncQueue(String id) {
    return (delete(syncQueue)..where((s) => s.id.equals(id))).go();
  }

  Future<void> incrementRetryCount(String id) async {
    final item = await (select(syncQueue)..where((s) => s.id.equals(id))).getSingle();
    await (update(syncQueue)..where((s) => s.id.equals(id))).write(SyncQueueCompanion(
      retryCount: Value(item.retryCount + 1),
    ));
  }
}

class JsonConverter extends TypeConverter<Map<String, dynamic>, String> {
  const JsonConverter();

  @override
  Map<String, dynamic> fromSql(String fromDb) {
    return jsonDecode(fromDb) as Map<String, dynamic>;
  }

  @override
  String toSql(Map<String, dynamic> value) {
    return jsonEncode(value);
  }
}