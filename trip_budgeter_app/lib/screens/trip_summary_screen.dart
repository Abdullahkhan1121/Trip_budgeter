import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class TripSummaryScreen extends StatelessWidget {
  final String tripId;

  const TripSummaryScreen({super.key, required this.tripId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Trip Summary")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("expenses")
            .where("tripId", isEqualTo: tripId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No expenses recorded yet"));
          }

          final expenses = snapshot.data!.docs;
          double total = 0;
          Map<String, double> categoryTotals = {};

          for (var doc in expenses) {
            final data = doc.data() as Map<String, dynamic>;
            final category = data["category"] ?? "Other";
            final amount = (data["amount"] as num).toDouble();
            total += amount;
            categoryTotals[category] = (categoryTotals[category] ?? 0) + amount;
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Total card
                Card(
                  color: Colors.blueAccent.shade100,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: const Icon(Icons.pie_chart, size: 40),
                    title: const Text("Total Spent",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("\$${total.toStringAsFixed(2)}"),
                  ),
                ),
                const SizedBox(height: 20),

                // Pie chart
                SizedBox(
                  height: 250,
                  child: PieChart(
                    PieChartData(
                      sections: categoryTotals.entries.map((entry) {
                        final percent = (entry.value / total) * 100;
                        return PieChartSectionData(
                          title: "${entry.key}\n${percent.toStringAsFixed(1)}%",
                          value: entry.value,
                          radius: 70,
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // List by category
                Expanded(
                  child: ListView(
                    children: categoryTotals.entries.map((entry) {
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: const Icon(Icons.label),
                          title: Text(entry.key),
                          trailing: Text(
                            "\$${entry.value.toStringAsFixed(2)}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black87),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
