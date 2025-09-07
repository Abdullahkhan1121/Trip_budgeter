import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AddExpenseScreen extends StatefulWidget {
  final String tripId; // ✅ the trip this expense belongs to
  final String? expenseId; // ✅ null = new expense
  final Map<String, dynamic>? expenseData; // ✅ existing data for editing

  const AddExpenseScreen({
    super.key,
    required this.tripId,
    this.expenseId,
    this.expenseData,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedCategory = "Food";
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  final List<String> _categories = ["Food", "Travel", "Stay", "Shopping", "Other"];

  @override
  void initState() {
    super.initState();
    if (widget.expenseData != null) {
      _titleController.text = widget.expenseData!["title"] ?? "";
      _amountController.text = (widget.expenseData!["amount"] ?? "").toString();
      _selectedCategory = widget.expenseData!["category"] ?? "Food";
      if (widget.expenseData!["date"] != null) {
        _selectedDate = (widget.expenseData!["date"] as Timestamp).toDate();
      }
    }
  }

  Future<void> _saveExpense() async {
    if (_titleController.text.trim().isEmpty ||
        _amountController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter all fields")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (widget.expenseId == null) {
        // Add New Expense
        await FirebaseFirestore.instance.collection("expenses").add({
          "tripId": widget.tripId,
          "title": _titleController.text.trim(),
          "amount": double.parse(_amountController.text.trim()),
          "category": _selectedCategory,
          "date": _selectedDate,
          "createdAt": FieldValue.serverTimestamp(),
        });
      } else {
        // Update Existing Expense
        await FirebaseFirestore.instance
            .collection("expenses")
            .doc(widget.expenseId)
            .update({
          "title": _titleController.text.trim(),
          "amount": double.parse(_amountController.text.trim()),
          "category": _selectedCategory,
          "date": _selectedDate,
          "updatedAt": FieldValue.serverTimestamp(),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.expenseId == null
                ? "Expense added successfully"
                : "Expense updated successfully"),
          ),
        );
        Navigator.pop(context); // ✅ Go back after saving
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null) {
      setState(() => _selectedDate = pickedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.expenseId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? "Edit Expense" : "Add Expense"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: "Expense Title",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Amount",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              items: _categories
                  .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedCategory = val!),
              decoration: const InputDecoration(
                labelText: "Category",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: Text("Date: ${DateFormat.yMMMd().format(_selectedDate)}"),
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _pickDate,
                ),
              ],
            ),
            const SizedBox(height: 25),
            ElevatedButton.icon(
              icon: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isLoading
                  ? "Saving..."
                  : isEditing
                      ? "Update Expense"
                      : "Save Expense"),
              onPressed: _isLoading ? null : _saveExpense,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
            )
          ],
        ),
      ),
    );
  }
}
