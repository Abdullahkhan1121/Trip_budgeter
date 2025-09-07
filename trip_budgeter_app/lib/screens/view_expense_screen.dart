import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'add_expense_screen.dart';
import 'trip_summary_screen.dart';

class ViewExpensesScreen extends StatefulWidget {
  final String tripId;

  const ViewExpensesScreen({super.key, required this.tripId});

  @override
  State<ViewExpensesScreen> createState() => _ViewExpensesScreenState();
}

class _ViewExpensesScreenState extends State<ViewExpensesScreen> {
  String? _selectedCategory; // for filtering

  final Map<String, IconData> _categoryIcons = {
    "Food": Icons.fastfood,
    "Travel": Icons.flight,
    "Stay": Icons.hotel,
    "Shopping": Icons.shopping_bag,
    "Other": Icons.category,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Trip Expenses"),
        actions: [
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: "View Summary",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TripSummaryScreen(tripId: widget.tripId),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddExpenseScreen(tripId: widget.tripId),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("expenses")
            .where("tripId", isEqualTo: widget.tripId)
            .orderBy("date", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No expenses found"));
          }

          final expenses = snapshot.data!.docs.where((doc) {
            if (_selectedCategory == null) return true;
            return doc["category"] == _selectedCategory;
          }).toList();

          // calculate total
          double total = 0;
          for (var doc in expenses) {
            total += (doc["amount"] as num).toDouble();
          }

          return Column(
            children: [
              // Total expenses card
              Card(
                margin: const EdgeInsets.all(12),
                color: Colors.greenAccent.shade100,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet, size: 40),
                  title: const Text(
                    "Total Expenses",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text("\$${total.toStringAsFixed(2)}"),
                ),
              ),

              // Filter dropdown
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButtonFormField<String?>(
                  value: _selectedCategory,
                  items: [
                    const DropdownMenuItem(value: null, child: Text("All Categories")),
                    ..._categoryIcons.keys.map(
                      (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() => _selectedCategory = val);
                  },
                  decoration: const InputDecoration(
                    labelText: "Filter by Category",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Expenses list
              Expanded(
                child: ListView.builder(
                  itemCount: expenses.length,
                  itemBuilder: (context, index) {
                    final doc = expenses[index];
                    final data = doc.data() as Map<String, dynamic>;

                    final title = data["title"] ?? "";
                    final amount = (data["amount"] as num).toDouble();
                    final category = data["category"] ?? "Other";
                    final date = (data["date"] as Timestamp).toDate();

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.greenAccent,
                          child: Icon(
                            _categoryIcons[category] ?? Icons.category,
                            color: Colors.black,
                          ),
                        ),
                        title: Text(title,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          "${DateFormat.yMMMd().format(date)} • $category",
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "\$${amount.toStringAsFixed(2)}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AddExpenseScreen(
                                      tripId: widget.tripId,
                                      expenseId: doc.id,   // ✅ pass id
                                      expenseData: data,   // ✅ pass data
                                    ),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text("Delete Expense"),
                                    content: const Text(
                                        "Are you sure you want to delete this expense?"),
                                    actions: [
                                      TextButton(
                                        child: const Text("Cancel"),
                                        onPressed: () => Navigator.pop(context, false),
                                      ),
                                      TextButton(
                                        child: const Text("Delete"),
                                        onPressed: () => Navigator.pop(context, true),
                                      ),
                                    ],
                                  ),
                                );

                                if (confirm == true) {
                                  await FirebaseFirestore.instance
                                      .collection("expenses")
                                      .doc(doc.id)
                                      .delete();
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
