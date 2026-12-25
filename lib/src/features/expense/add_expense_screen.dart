import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'dart:io';
import '../../core/models/expense.dart';
import '../../core/models/vehicle.dart';
import '../../core/models/currency.dart';
import '../../core/providers/database_provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/database/app_database.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  final VehicleModel? selectedVehicle;
  final ExpenseModel? existingExpense;
  final ExpenseCategory selectedCategory;

  const AddExpenseScreen({
    super.key,
    this.selectedVehicle,
    this.existingExpense,
    this.selectedCategory = ExpenseCategory.fuel,
  });

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _odometerController = TextEditingController();
  final _notesController = TextEditingController();
  final _vendorNameController = TextEditingController();
  final _pricePerLiterController = TextEditingController();
  final _litersController = TextEditingController();

  ExpenseCategory _selectedCategory = ExpenseCategory.fuel;
  FuelType? _selectedFuelType;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  VehicleModel? _selectedVehicle;
  XFile? _receiptImage;
  bool _isLoading = false;
  bool _isScanning = false;
  bool _aiExtracted = false;
  AIConfidence? _aiConfidence;

  @override
  void initState() {
    super.initState();
    _selectedVehicle = widget.selectedVehicle;
    _selectedCategory = widget.selectedCategory;
    if (widget.existingExpense != null) {
      _populateFromExisting(widget.existingExpense!);
    }
  }

  void _populateFromExisting(ExpenseModel expense) {
    _amountController.text = expense.amount.toString();
    _odometerController.text = expense.odometer?.toString() ?? '';
    _notesController.text = expense.notes ?? '';
    _vendorNameController.text = expense.vendorName ?? '';
    _pricePerLiterController.text = expense.pricePerLiter?.toString() ?? '';
    _litersController.text = expense.liters?.toString() ?? '';
    _selectedCategory = expense.category;
    _selectedFuelType = expense.fuelType;
    _selectedDate = expense.date;
    _selectedTime = TimeOfDay.fromDateTime(expense.date);
    _receiptImage = expense.receiptImagePath != null ? XFile(expense.receiptImagePath!) : null;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _odometerController.dispose();
    _notesController.dispose();
    _vendorNameController.dispose();
    _pricePerLiterController.dispose();
    _litersController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _receiptImage = picked);
      _scanReceipt(picked);
    }
  }

  Future<void> _scanReceipt(XFile image) async {
    setState(() => _isScanning = true);
    try {
      final inputImage = InputImage.fromFilePath(image.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      if (mounted) {
        final extractedText = recognizedText.text;
        _parseRecognizedText(extractedText);
        if (_amountController.text.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Receipt scanned and parsed successfully')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Receipt scanned but no amount detected')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receipt scanning failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _parseRecognizedText(String text) {
    final lines = text.split('\n');
    double? detectedAmount;
    String? detectedVendor;
    double? detectedLiters;
    double? detectedPricePerLiter;

    // Search each line for amount-like patterns (numbers with currency symbols or decimal amounts)
    final currencySymbols = ['৳', 'Tk', '\$', '€', '₹'];
    final amountPattern = RegExp(r'[\d,]+\.?\d*');

    // ignore: unused_local_variable
String? lastAmountLine;
    for (final line in lines) {
      final hasCurrency = currencySymbols.any((sym) => line.contains(sym));
      if (hasCurrency || amountPattern.hasMatch(line)) {
        final match = amountPattern.firstMatch(line);
        if (match != null) {
          final amountStr = match.group(0)!.replaceAll(',', '');
          final amount = double.tryParse(amountStr);
          if (amount != null && amount > 0) {
            lastAmountLine = line;
            detectedAmount = amount;
          }
        }
      }
    }

    // If no line has currency, look for lines with numbers that look like amounts
    if (detectedAmount == null) {
      for (final line in lines) {
        final match = amountPattern.firstMatch(line);
        if (match != null) {
          final amountStr = match.group(0)!.replaceAll(',', '');
          final amount = double.tryParse(amountStr);
          if (amount != null && amount > 0 && amount < 10000) {
            detectedAmount = amount;
            break;
          }
        }
      }
    }

    // Detect vendor name (first non-empty line that isn't just a number)
    for (final line in lines) {
      if (line.isNotEmpty &&
          !RegExp(r'^\d+(\.?\d*)?$').hasMatch(line.trim()) &&
          !line.contains('৳') &&
          !line.contains('Tk') &&
          !line.contains('\$') &&
          !line.contains('€')) {
        detectedVendor = line.trim();
        break;
      }
    }

    // Detect liters (look for "liter", "gal", "gallon" keywords or patterns like "XX ltr")
    final literPattern = RegExp(r'(\d+(?:\.\d+)?)\s*[lL]iter|(\d+(?:\.\d+)?)\s*[gG]al|(\d+(?:\.\d+)?)\s*[lL][tT][rR]|(\d+(?:\.\d+)?)\s*ltr', caseSensitive: false);
    for (final match in literPattern.allMatches(text)) {
      final numStr = match.group(0);
      // Extract just the number part
      final numMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(numStr!);
      if (numMatch != null) {
        detectedLiters = double.tryParse(numMatch.group(0)!);
        if (detectedLiters! > 0) break;
      }
    }

    // Detect price per liter (look for patterns like "price/liter", "per liter", "$/liter")
    final pricePerLiterPattern = RegExp(r'(\d+(?:\.\d+)?)\s*/\s*[lL]iter|per\s+[lL]iter', caseSensitive: false);
    for (final match in pricePerLiterPattern.allMatches(text)) {
      final numMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(match.group(0)!);
      if (numMatch != null) {
        detectedPricePerLiter = double.tryParse(numMatch.group(0)!);
        if (detectedPricePerLiter! > 0) break;
      }
    }

    if (mounted) {
      setState(() {
        _amountController.text = detectedAmount?.toStringAsFixed(2) ?? '';
        _vendorNameController.text = detectedVendor ?? '';
        _litersController.text = detectedLiters?.toStringAsFixed(2) ?? '';
        _pricePerLiterController.text = detectedPricePerLiter?.toStringAsFixed(2) ?? '';
        _aiExtracted = true;
        _aiConfidence = AIConfidence.medium;
      });
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedVehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a vehicle')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final now = DateTime.now().toUtc();
      final authService = ref.read(authServiceProvider);
      final userId = authService.currentUser?.id ?? '';
      final currencyCode = ref.read(settingsProvider('currency')).valueOrNull;
      final currency = currencyCode != null && currencyCode.isNotEmpty
          ? Currency.fromCode(currencyCode)
          : Currency.bdt;

      final expense = ExpenseModel(
            id: widget.existingExpense?.id ?? const Uuid().v4(),
            userId: userId,
            vehicleId: _selectedVehicle!.id,
            category: _selectedCategory,
            fuelType: _selectedFuelType,
            amount: double.parse(_amountController.text),
            currency: currency,
            liters: _litersController.text.isEmpty ? null : double.parse(_litersController.text),
            pricePerLiter: _pricePerLiterController.text.isEmpty ? null : double.parse(_pricePerLiterController.text),
            odometer: _odometerController.text.isEmpty ? null : int.parse(_odometerController.text),
            date: DateTime(
              _selectedDate.year,
              _selectedDate.month,
              _selectedDate.day,
              _selectedTime.hour,
              _selectedTime.minute,
            ),
            vendorName: _vendorNameController.text.isEmpty ? null : _vendorNameController.text,
            notes: _notesController.text.isEmpty ? null : _notesController.text,
            receiptImagePath: _receiptImage?.path,
            receiptImageUrl: null,
            createdAt: widget.existingExpense?.createdAt ?? now,
            updatedAt: now,
            syncStatus: SyncStatus.pending,
            isDeleted: false,
            aiExtracted: _aiExtracted,
            aiConfidence: _aiConfidence,
          );

      await ref.read(appDatabaseProvider).insertExpense(
        ExpensesCompanion(
          id: Value(expense.id),
          userId: Value(expense.userId),
          vehicleId: Value(expense.vehicleId),
          category: Value(expense.category),
          fuelType: Value(expense.fuelType),
          amount: Value(expense.amount),
          currency: Value(expense.currency),
          liters: Value(expense.liters),
          pricePerLiter: Value(expense.pricePerLiter),
          odometer: Value(expense.odometer),
          date: Value(expense.date),
          vendorName: Value(expense.vendorName),
          notes: Value(expense.notes),
          receiptImagePath: Value(expense.receiptImagePath),
          receiptImageUrl: Value(expense.receiptImageUrl),
          createdAt: Value(expense.createdAt),
          updatedAt: Value(expense.updatedAt),
          syncStatus: Value(expense.syncStatus),
          isDeleted: Value(expense.isDeleted),
          aiExtracted: Value(expense.aiExtracted),
          aiConfidence: Value(expense.aiConfidence),
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.existingExpense != null
                ? 'Expense updated successfully'
                : 'Expense added successfully'),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving expense: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehiclesAsync = ref.watch(allVehiclesProvider('')); // userId will be filled by auth

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingExpense != null ? 'Edit Expense' : 'Add Expense'),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveExpense,
              child: Text(
                widget.existingExpense != null ? 'Update' : 'Save',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Vehicle Selector
            vehiclesAsync.when(
              data: (vehicles) => DropdownButtonFormField<VehicleModel?>(
                initialValue: _selectedVehicle,
                decoration: const InputDecoration(
                  labelText: 'Vehicle *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.directions_car),
                ),
                items: vehicles.map((v) => DropdownMenuItem<VehicleModel?>(
                  value: v,
                  child: Text('${v.nickname} (${v.type.label})'),
                )).toList(),
                onChanged: (v) => setState(() => _selectedVehicle = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error loading vehicles: $e'),
            ),
            const SizedBox(height: 16),

            // Category Selector
            DropdownButtonFormField<ExpenseCategory>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category),
              ),
              items: ExpenseCategory.values.map((c) => DropdownMenuItem(
                value: c,
                child: Text(c.displayName),
              )).toList(),
              onChanged: (c) {
                if (c != null) {
                  setState(() {
                    _selectedCategory = c;
                    if (c != ExpenseCategory.fuel) _selectedFuelType = null;
                  });
                }
              },
            ),
            const SizedBox(height: 16),

            // Fuel Type (only for fuel category)
            if (_selectedCategory == ExpenseCategory.fuel)
              DropdownButtonFormField<FuelType>(
                initialValue: _selectedFuelType,
                decoration: const InputDecoration(
                  labelText: 'Fuel Type *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_gas_station),
                ),
                items: FuelType.values.map((f) => DropdownMenuItem(
                  value: f,
                  child: Text(f.displayName),
                )).toList(),
                onChanged: (f) => setState(() => _selectedFuelType = f),
                validator: (f) => f == null ? 'Required for fuel expenses' : null,
              ),
            if (_selectedCategory == ExpenseCategory.fuel) const SizedBox(height: 16),

            // Amount
            TextFormField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'Amount *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
                hintText: '0.00',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                final amount = double.tryParse(v);
                if (amount == null || amount <= 0) return 'Enter valid amount';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Price per Liter & Liters (for fuel)
            if (_selectedCategory == ExpenseCategory.fuel) ...[
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _pricePerLiterController,
                      decoration: const InputDecoration(
                        labelText: 'Price/Liter (BDT)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.price_change),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _litersController,
                      decoration: const InputDecoration(
                        labelText: 'Liters',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.opacity),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // Odometer
            TextFormField(
              controller: _odometerController,
              decoration: const InputDecoration(
                labelText: 'Odometer Reading (km)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.speed),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),

            // Vendor Name
            TextFormField(
              controller: _vendorNameController,
              decoration: const InputDecoration(
                labelText: 'Vendor Name (optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.store),
                hintText: 'e.g., Shell, Caltex',
              ),
            ),
            const SizedBox(height: 16),

            // Date & Time
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(DateFormat('MMM dd, yyyy').format(_selectedDate)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: InkWell(
                    onTap: _pickTime,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Time *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.access_time),
                      ),
                      child: Text(_selectedTime.format(context)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.note),
                hintText: 'Any additional details...',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            // Receipt Image
            const Text('Receipt', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            if (_receiptImage != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_receiptImage!.path),
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => setState(() => _receiptImage = null),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _isScanning ? null : _showImageSourceDialog,
              icon: _isScanning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.receipt_long),
              label: Text(_isScanning ? 'Scanning...' : 'Add Receipt'),
            ),
            const SizedBox(height: 8),
            if (_isScanning)
              const Text(
                'Extracting text from receipt...',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }
}