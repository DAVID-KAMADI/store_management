// ========================= home.dart =========================

// ignore_for_file: use_build_context_synchronously, avoid_print



// ========================= part_registration_page.dart =========================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PartRegistrationPage extends StatefulWidget {
  final String tagEPC;

  const PartRegistrationPage({super.key, required this.tagEPC});

  @override
  State<PartRegistrationPage> createState() => _PartRegistrationPageState();
}

class _PartRegistrationPageState extends State<PartRegistrationPage> {
  final _formKey = GlobalKey<FormState>();

  final partName = TextEditingController();
  final partNumber = TextEditingController();
  final serialNumber = TextEditingController();
  final manufacturer = TextEditingController();
  final location = TextEditingController();

  String condition = 'NEW';

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(context, {
      'tagEPC': widget.tagEPC,
      'partName': partName.text,
      'partNumber': partNumber.text,
      'serialNumber': serialNumber.text,
      'manufacturer': manufacturer.text,
      'location': location.text,
      'condition': condition,
      'status': 'IN_STOCK',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register Part')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Text('Tag: ${widget.tagEPC}'),
              const SizedBox(height: 10),

              _field(partName, 'Part Name'),
              _field(partNumber, 'Part Number'),
              _field(serialNumber, 'Serial Number'),
              _field(manufacturer, 'Manufacturer'),
              _field(location, 'Location'),

              DropdownButtonFormField(
                value: condition,
                items: ['NEW', 'USED', 'REPAIRED']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => setState(() => condition = v!),
              ),

              const SizedBox(height: 20),

              ElevatedButton(onPressed: _save, child: const Text('Save'))
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        validator: (v) => v!.isEmpty ? 'Required' : null,
      ),
    );
  }
}
