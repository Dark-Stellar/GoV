import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/providers/database_provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/models/currency.dart';
import '../../core/models/expense.dart';
import '../../core/models/vehicle.dart';

// Files that will call this widget:
// - lib/src/features/auth/auth_gate.dart (when user is authenticated and onboarding complete)

// No existing file serves the same purpose - this is the main dashboard screen

// Data schemas it reads/writes:
// - VehicleModels table (via allVehiclesProvider)
// - Settings table: currency key
// - ExpenseModels table (for KPI calculations)

// User's verbatim instruction: "@C:\Users\kfaha\Downloads\gov_development_phase_prd.md based on this build the app"

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.read(authServiceProvider);
    final userId = authService.currentUser?.id ?? '';
    final vehiclesAsync = ref.watch(allVehiclesProvider(userId));
    final currencyAsync = ref.watch(settingsProvider('currency'));

    return Scaffold(
      appBar: AppBar(
        title: const Text('GoV'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddExpenseModelBottomSheet(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // TODO: Navigate to settings
            },
          ),
        ],
      ),
      body: vehiclesAsync.when(
        data: (vehicles) {
          if (vehicles.isEmpty) {
            return _buildEmptyState(context);
          }
          return _buildDashboard(context, ref, vehicles, currencyAsync);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_car, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No vehicles yet',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first vehicle to start tracking',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              // TODO: Navigate to add vehicle
            },
            icon: const Icon(Icons.add),
            label: const Text('Add VehicleModel'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, WidgetRef ref, List<VehicleModel> vehicles, AsyncValue<String?> currencyAsync) {
    final currency = Currency.values.firstWhere(
      (c) => c.name == (currencyAsync.valueOrNull ?? 'bdt'),
      orElse: () => Currency.bdt,
    );

    final selectedVehicleModel = vehicles.first;
    final authService = ref.read(authServiceProvider);
    final userId = authService.currentUser?.id ?? '';
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    final fuelExpenseModelAsync = ref.watch(totalFuelExpenseProvider((
      userId: userId,
      vehicleId: selectedVehicleModel.id,
      startDate: startOfMonth,
      endDate: endOfMonth,
    )));
    final maintenanceExpenseModelAsync = ref.watch(totalMaintenanceExpenseProvider((
      userId: userId,
      vehicleId: selectedVehicleModel.id,
      startDate: startOfMonth,
      endDate: endOfMonth,
    )));
    final avgEconomyAsync = ref.watch(averageFuelEconomyProvider((
      userId: userId,
      vehicleId: selectedVehicleModel.id,
    )));
    final totalDistanceAsync = ref.watch(totalDistanceProvider((
      userId: userId,
      vehicleId: selectedVehicleModel.id,
    )));
    final expensesAsync = ref.watch(expensesProvider((
      userId: userId,
      vehicleId: selectedVehicleModel.id,
      startDate: startOfMonth,
      endDate: endOfMonth,
    )));
    final allExpensesAsync = ref.watch(expensesProvider((
      userId: userId,
      vehicleId: selectedVehicleModel.id,
      startDate: null,
      endDate: null,
    )));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // VehicleModel selector
        if (vehicles.length > 1) ...[
          DropdownButtonFormField<VehicleModel>(
            initialValue: selectedVehicleModel,
            items: vehicles.map<DropdownMenuItem<VehicleModel>>((v) => DropdownMenuItem(value: v, child: Text(v.nickname))).toList(),
            onChanged: (v) {},
            decoration: const InputDecoration(labelText: 'Active VehicleModel'),
          ),
          const SizedBox(height: 16),
        ],
        // KPI Cards
        fuelExpenseModelAsync.when(
          data: (fuelExpenseModel) => Row(
            children: [
              Expanded(child: _KpiCard(
                title: 'This Month',
                value: currency.format(fuelExpenseModel),
                subtitle: 'Fuel',
                icon: Icons.local_gas_station,
              )),
              const SizedBox(width: 12),
              maintenanceExpenseModelAsync.when(
                data: (maintenanceExpenseModel) => Expanded(child: _KpiCard(
                  title: 'This Month',
                  value: currency.format(maintenanceExpenseModel),
                  subtitle: 'Maintenance',
                  icon: Icons.build,
                )),
                loading: () => const Expanded(child: _KpiCard(title: 'This Month', value: '...', subtitle: 'Maintenance', icon: Icons.build)),
                error: (_, _) => const Expanded(child: _KpiCard(title: 'This Month', value: 'Error', subtitle: 'Maintenance', icon: Icons.build)),
              ),
            ],
          ),
          loading: () => Row(
            children: [
              const Expanded(child: _KpiCard(title: 'This Month', value: '...', subtitle: 'Fuel', icon: Icons.local_gas_station)),
              const SizedBox(width: 12),
              const Expanded(child: _KpiCard(title: 'This Month', value: '...', subtitle: 'Maintenance', icon: Icons.build)),
            ],
          ),
          error: (_, _) => Row(
            children: [
              const Expanded(child: _KpiCard(title: 'This Month', value: 'Error', subtitle: 'Fuel', icon: Icons.local_gas_station)),
              const SizedBox(width: 12),
              const Expanded(child: _KpiCard(title: 'This Month', value: 'Error', subtitle: 'Maintenance', icon: Icons.build)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: avgEconomyAsync.when(
              data: (economy) => _KpiCard(
                title: 'Avg Economy',
                value: economy > 0 ? '${economy.toStringAsFixed(1)} km/L' : 'N/A',
                subtitle: '',
                icon: Icons.speed,
              ),
              loading: () => const _KpiCard(title: 'Avg Economy', value: '...', subtitle: '', icon: Icons.speed),
              error: (_, _) => const _KpiCard(title: 'Avg Economy', value: 'Error', subtitle: '', icon: Icons.speed),
            )),
            const SizedBox(width: 12),
            Expanded(child: totalDistanceAsync.when(
              data: (distance) => _KpiCard(
                title: 'Total Distance',
                value: distance > 0 ? '${distance.toString()} km' : 'N/A',
                subtitle: '',
                icon: Icons.straighten,
              ),
              loading: () => const _KpiCard(title: 'Total Distance', value: '...', subtitle: '', icon: Icons.straighten),
              error: (_, _) => const _KpiCard(title: 'Total Distance', value: 'Error', subtitle: '', icon: Icons.straighten),
            )),
          ],
        ),
        const SizedBox(height: 24),
        // Dynamic data visualization
        Text('Spending Overview', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _buildCharts(context, ref, expensesAsync, allExpensesAsync, currencyAsync),
        const SizedBox(height: 24),
        // Quick Actions
        Text('Quick Actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.5,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _ActionCard(
              icon: Icons.local_gas_station,
              label: 'Log Fuel',
              onTap: () => _navigateToAddExpenseModel(context, ExpenseCategory.fuel, ref),
            ),
            _ActionCard(
              icon: Icons.build,
              label: 'Log Maintenance',
              onTap: () => _navigateToAddExpenseModel(context, ExpenseCategory.servicing, ref),
            ),
            _ActionCard(
              icon: Icons.receipt_long,
              label: 'Scan Receipt',
              onTap: () => _showAddExpenseModelBottomSheet(context, ref),
            ),
            _ActionCard(
              icon: Icons.map,
              label: 'Find Stations',
              onTap: () {
                // TODO: Navigate to map screen
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        // Recent ExpenseModels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent ExpenseModels', style: Theme.of(context).textTheme.titleLarge),
            TextButton(onPressed: () {}, child: const Text('View All')),
          ],
        ),
        const SizedBox(height: 8),
        expensesAsync.when(
          data: (expenses) {
            if (expenses.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('No expenses yet. Tap "Log Fuel" to add your first entry.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
                ),
              );
            }
            return Column(
              children: expenses.take(5).map((expense) => _ExpenseModelListItem(
                expense: expense,
                currency: currency,
              )).toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error loading expenses: $e',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.red[600])),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCharts(BuildContext context, WidgetRef ref, AsyncValue<List<ExpenseModel>> expensesAsync, AsyncValue<List<ExpenseModel>> allExpensesAsync, AsyncValue<String?> currencyAsync) {
    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('By Category', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Expanded(
                    child: expensesAsync.when(
                      data: (expenses) {
                        final now = DateTime.now();
                        final monthExpenses = expenses.where((e) =>
                            e.date.year == now.year && e.date.month == now.month).toList();
                        final fuel = monthExpenses.where((e) => e.category == ExpenseCategory.fuel).fold<double>(
                          0, (sum, e) => sum + e.amount);
                        final maintenance = monthExpenses.where((e) => e.category == ExpenseCategory.servicing).fold<double>(
                          0, (sum, e) => sum + e.amount);
                        final other = monthExpenses.fold<double>(0, (sum, e) => sum + e.amount) - fuel - maintenance;
                        return PieChart(
                          PieChartData(
                            sections: [
                              if (fuel > 0) PieChartSectionData(value: fuel, title: 'Fuel', color: Colors.blue),
                              if (maintenance > 0) PieChartSectionData(value: maintenance, title: 'Maintenance', color: Colors.green),
                              if (other > 0) PieChartSectionData(value: other, title: 'Other', color: Colors.orange),
                            ],
                            centerSpaceRadius: 40,
                            sectionsSpace: 4,
                          ),
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('Error: $e')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Monthly Spending', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Expanded(
                    child: allExpensesAsync.when(
                      data: (expenses) {
                        final now = DateTime.now();
                        final monthly = <double>[0, 0, 0, 0, 0, 0];
                        for (final e in expenses) {
                          final diffMonths = (now.year - e.date.year) * 12 + (now.month - e.date.month);
                          if (diffMonths >= 0 && diffMonths < 6) {
                            monthly[5 - diffMonths] += e.amount;
                          }
                        }
                        final max = monthly.fold<double>(0, (a, b) => a > b ? a : b);
                        return BarChart(
                          BarChartData(
                            barGroups: List.generate(6, (i) => BarChartGroupData(
                              x: i,
                              barRods: [BarChartRodData(toY: monthly[i], width: 16, color: Colors.teal)],
                            )),
                            maxY: max > 0 ? max * 1.2 : 10,
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, _) {
                                    final i = value.toInt().clamp(0, 5);
                                    final month = DateTime(now.year, now.month - 5 + i);
                                    return Text(DateFormat.MMM().format(month));
                                  },
                                ),
                              ),
                              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                          ),
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('Error: $e')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _navigateToAddExpenseModel(BuildContext context, ExpenseCategory category, WidgetRef ref) {
    final authService = ref.read(authServiceProvider);
    final userId = authService.currentUser?.id ?? '';
    final vehiclesAsync = ref.read(allVehiclesProvider(userId));
    vehiclesAsync.whenData((vehicles) {
      if (vehicles.isNotEmpty) {
        context.push('/expense/add', extra: {
          'category': category,
          'vehicle': vehicles.first,
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add a vehicle first')),
        );
      }
    });
  }

  void _showAddExpenseModelBottomSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.local_gas_station),
              title: const Text('Log Fuel'),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddExpenseModel(context, ExpenseCategory.fuel, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.build),
              title: const Text('Log Maintenance'),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddExpenseModel(context, ExpenseCategory.servicing, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text('Scan Receipt'),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddExpenseModel(context, ExpenseCategory.fuel, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.more_horiz),
              title: const Text('Other ExpenseModel'),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddExpenseModel(context, ExpenseCategory.custom, ref);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  const _KpiCard({required this.title, required this.value, required this.subtitle, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            if (subtitle.isNotEmpty) Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionCard({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpenseModelListItem extends StatelessWidget {
  final ExpenseModel expense;
  final Currency currency;

  const _ExpenseModelListItem({required this.expense, required this.currency});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        expense.category == ExpenseCategory.fuel ? Icons.local_gas_station : Icons.build,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(expense.category.displayName),
      subtitle: Text(DateFormat('MMM d, yyyy').format(expense.date)),
      trailing: Text(
        currency.format(expense.amount),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}