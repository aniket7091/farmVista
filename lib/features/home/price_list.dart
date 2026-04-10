import 'package:flutter/material.dart';
import '../../widgets/translated_text.dart';
import 'model/sell_model.dart';

class SellResultsPage extends StatefulWidget {
  final List<SellItem> items;

  const SellResultsPage({super.key, required this.items});

  @override
  State<SellResultsPage> createState() => _SellResultsPageState();
}

class _SellResultsPageState extends State<SellResultsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sell Results")),
      body: ListView.builder(
        itemCount: widget.items.length,
        itemBuilder: (context, index) {
          final item = widget.items[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListTile(
              title: TranslatedText(item.crop),
              subtitle: TranslatedText("${item.state} - ${item.pincode}"),
              trailing: TranslatedText("\$${item.price}"),
            ),
          );
        },
      ),
    );
  }
}
