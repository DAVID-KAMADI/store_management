import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReceivingPartsPage extends StatefulWidget {
  final List<String> scannedTags;

  const ReceivingPartsPage({super.key, required this.scannedTags});

  @override
  State<ReceivingPartsPage> createState() => _ReceivingPartsPageState();
}

class _ReceivingPartsPageState extends State<ReceivingPartsPage> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 🔹 Controllers
  final partNumber = TextEditingController();
  final description = TextEditingController();
  final aircraft = TextEditingController();
  final serialNumber = TextEditingController();
  final quantity = TextEditingController();
  final orderNumber = TextEditingController();
  final invoiceNumber = TextEditingController();
  final awbNumber = TextEditingController();
  final fumasGrn = TextEditingController();
  final bookGrn = TextEditingController();
  final remarks = TextEditingController();
  final specialNotes = TextEditingController();
  final movementNumber = TextEditingController();

  String condition = 'NEW';

  String? _selectedTag;
  final Set<String> _savedTags = {};

  // ---------------------------------------------------------
  void _selectTag(String tag) {
    setState(() {
      _selectedTag = tag;

      // Clear form
      partNumber.clear();
      description.clear();
      aircraft.clear();
      serialNumber.clear();
      quantity.clear();
      orderNumber.clear();
      invoiceNumber.clear();
      awbNumber.clear();
      fumasGrn.clear();
      bookGrn.clear();
      remarks.clear();
      specialNotes.clear();
      movementNumber.clear();
    });
  }

  // ---------------------------------------------------------
  Future<void> _saveSingleTag() async {
    if (_selectedTag == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select a tag first")),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    try {
      // 🔹 Create readable + unique document ID
      final docId =
          "${description.text.trim()}_${_selectedTag}".replaceAll(" ", "_");

      await _db.collection('receiving_parts').doc(docId).set({
        "tagEPC": _selectedTag,
        "description": description.text.trim(),
        "partNumber": partNumber.text.trim(),
        "aircraft": aircraft.text.trim(),
        "serialNumber": serialNumber.text.trim(),
        "quantity": int.tryParse(quantity.text) ?? 0,
        "condition": condition,
        "orderNumber": orderNumber.text.trim(),
        "invoiceNumber": invoiceNumber.text.trim(),
        "awbNumber": awbNumber.text.trim(),
        "fumasGrn": fumasGrn.text.trim(),
        "bookGrn": bookGrn.text.trim(),
        "remarks": remarks.text.trim(),
        "specialNotes": specialNotes.text.trim(),
        "movementNumber": movementNumber.text.trim(),
        "status": "RECEIVED",
        "createdAt": FieldValue.serverTimestamp(),
      });

      setState(() {
        _savedTags.add(_selectedTag!);
        _selectedTag = null;
      });

      _formKey.currentState!.reset();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tag saved to Firebase ✅")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving: $e")),
      );
    }
  }

  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Receive Parts"),
        backgroundColor: const Color(0xFF063052),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text("Select Tag", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            Container(
              height: 120,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListView.builder(
                itemCount: widget.scannedTags.length,
                itemBuilder: (context, index) {
                  final tag = widget.scannedTags[index];
                  final isSaved = _savedTags.contains(tag);

                  return ListTile(
                    title: Text(tag),
                    trailing: isSaved
                        ? const Icon(Icons.check, color: Colors.green)
                        : null,
                    selected: _selectedTag == tag,
                    selectedTileColor: Colors.blue[50],
                    onTap: isSaved ? null : () => _selectTag(tag),
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            if (_selectedTag != null)
              Text("Selected: $_selectedTag",
                  style: const TextStyle(fontWeight: FontWeight.bold)),

            const SizedBox(height: 10),

            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    _field(partNumber, "Part Number"),
                    _field(description, "Description"),
                    _field(aircraft, "Aircraft"),
                    _field(serialNumber, "Serial Number"),
                    _field(quantity, "Quantity"),

                    DropdownButtonFormField<String>(
                      value: condition,
                      items: ['NEW', 'USED', 'REPAIRED']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (val) => setState(() => condition = val!),
                      decoration: const InputDecoration(labelText: "Condition"),
                    ),

                    _field(orderNumber, "OR Number"),
                    _field(invoiceNumber, "Invoice Number"),
                    _field(awbNumber, "AWB Number"),
                    _field(fumasGrn, "FUMAS GRN"),
                    _field(bookGrn, "BOOK GRN"),
                    _field(remarks, "Remarks"),
                    _field(specialNotes, "Special Notes"),
                    _field(movementNumber, "Movement Number"),

                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _saveSingleTag,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF063052),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text("Save Tag"),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        validator: (value) =>
            value == null || value.isEmpty ? "Required" : null,
      ),
    );
  }
}