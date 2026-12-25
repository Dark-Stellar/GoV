import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../models/vehicle.dart' show VehicleModel;
import '../models/expense.dart' show ExpenseModel;

// Files that will call this provider:
// - lib/src/features/onboarding/onboarding_screen.dart (for vehicle setup)
// - lib/src/features/dashboard/dashboard_screen.dart (for KPIs and charts)
// - lib/src/features/expenses/expense_list_screen.dart (for expense listing)
// - lib/src/features/expenses/add_expense_screen.dart (for adding expenses)
// - lib/src/features/settings/settings_screen.dart (for settings management)
// - lib/src/features/vehicles/vehicle_list_screen.dart (for vehicle management)
// - lib/src/core/services/sync_service.dart (for sync queue operations)

// No existing file serves the same purpose - this is the first Riverpod provider file for database access

// Data schemas it reads/writes:
// - Vehicles table (id, userId, type, nickname, plateNumber, fuelType, startingOdometer, isArchived, createdAt, updatedAt, syncStatus, isDeleted)
// - Expenses table (id, userId, vehicleId, category, fuelType, amount, currency, liters, pricePerLiter, odometer, date, vendorName, notes, receiptImagePath, receiptImageUrl, createdAt, updatedAt, syncStatus, isDeleted, aiExtracted, aiConfidence)
// - Settings table (key, value)
// - SyncQueue table (id, tableName, recordId, operation, data, createdAt, retryCount)

// User's verbatim instruction: "@C:\Users\kfaha\Downloads\gov_development_phase_prd.md based on this build the app"

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

final vehiclesDaoProvider = Provider((ref) => ref.watch(appDatabaseProvider).vehicles);
final expensesDaoProvider = Provider((ref) => ref.watch(appDatabaseProvider).expenses);
final settingsDaoProvider = Provider((ref) => ref.watch(appDatabaseProvider).settings);
final syncQueueDaoProvider = Provider((ref) => ref.watch(appDatabaseProvider).syncQueue);

final allVehiclesProvider = FutureProvider.family<List<VehicleModel>, String>((ref, userId) {
  return ref.watch(appDatabaseProvider).getAllVehicles(userId);
});

final vehicleProvider = FutureProvider.family<VehicleModel?, String>((ref, id) {
  return ref.watch(appDatabaseProvider).getVehicle(id);
});

final expensesProvider = FutureProvider.family<List<ExpenseModel>, ({String userId, String? vehicleId, DateTime? startDate, DateTime? endDate})>((ref, params) {
  return ref.watch(appDatabaseProvider).getExpenses(
    params.userId,
    vehicleId: params.vehicleId,
    startDate: params.startDate,
    endDate: params.endDate,
  );
});

final settingsProvider = FutureProvider.family<String?, String>((ref, key) {
  return ref.watch(appDatabaseProvider).getSetting(key);
});

final pendingSyncItemsProvider = FutureProvider<List<SyncQueueData>>((ref) {
  return ref.watch(appDatabaseProvider).getPendingSyncItems();
});

// KPI Providers
final totalFuelExpenseProvider = FutureProvider.family<double, ({String userId, String vehicleId, DateTime startDate, DateTime endDate})>((ref, params) {
  return ref.watch(appDatabaseProvider).getTotalFuelExpense(
    params.userId,
    params.vehicleId,
    params.startDate,
    params.endDate,
  );
});

final totalMaintenanceExpenseProvider = FutureProvider.family<double, ({String userId, String vehicleId, DateTime startDate, DateTime endDate})>((ref, params) {
  return ref.watch(appDatabaseProvider).getTotalMaintenanceExpense(
    params.userId,
    params.vehicleId,
    params.startDate,
    params.endDate,
  );
});

final averageFuelEconomyProvider = FutureProvider.family<double, ({String userId, String vehicleId})>((ref, params) {
  return ref.watch(appDatabaseProvider).getAverageFuelEconomy(params.userId, params.vehicleId);
});

final totalDistanceProvider = FutureProvider.family<int, ({String userId, String vehicleId})>((ref, params) {
  return ref.watch(appDatabaseProvider).getTotalDistance(params.userId, params.vehicleId);
});

final databaseDisposer = Provider.autoDispose<void>((ref) {
  ref.onDispose(() {
    ref.read(appDatabaseProvider).close();
  });
});