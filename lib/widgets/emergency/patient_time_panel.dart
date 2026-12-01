import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/emergency_patient.dart';

class PatientTimePanel extends StatefulWidget {
  const PatientTimePanel({
    super.key,
    required this.patients,
    required this.selectedPatientId,
    required this.onPatientSelected,
    required this.onAddPatient,
    this.compact = false,
    this.onSettingsPressed,
  });

  final List<EmergencyPatient> patients;
  final String selectedPatientId;
  final ValueChanged<String> onPatientSelected;
  final VoidCallback onAddPatient;
  final bool compact;
  final VoidCallback? onSettingsPressed;

  @override
  State<PatientTimePanel> createState() => _PatientTimePanelState();
}

class _PatientTimePanelState extends State<PatientTimePanel> {
  static const _teal = Color(0xFF176B72);
  late DateTime _now;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final date =
        '${_now.year}/${_twoDigits(_now.month)}/${_twoDigits(_now.day)}';
    final time =
        '${_twoDigits(_now.hour)}:${_twoDigits(_now.minute)}:${_twoDigits(_now.second)}';
    final patients = widget.patients;
    final selectedPatientId = widget.selectedPatientId;
    final compact = widget.compact;

    if (compact) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.access_time, color: _teal, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (patients.isEmpty)
              const Text('尚無病人', style: TextStyle(color: Colors.blueGrey))
            else
              DropdownButton<String>(
                value: selectedPatientId,
                underline: const SizedBox.shrink(),
                icon: const Icon(Icons.arrow_drop_down, color: _teal),
                items: [
                  for (final patient in patients)
                    DropdownMenuItem(
                      value: patient.id,
                      child: Text(patient.name),
                    ),
                ],
                onChanged: (id) {
                  if (id != null) widget.onPatientSelected(id);
                },
              ),
            IconButton(
              tooltip: '新增病人',
              onPressed: widget.onAddPatient,
              icon: const Icon(Icons.person_add_alt_1, color: _teal),
            ),
          ],
        ),
      );
    }

    return Container(
      color: const Color(0xFFF0F3F4),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
      child: Column(
        children: [
          const Icon(Icons.medical_services_outlined, color: _teal, size: 28),
          const SizedBox(height: 12),
          Text(
            date,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          Text(
            time,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  '病人清單',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${patients.length} 位',
                style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final patient in patients) ...[
                  _PatientTile(
                    name: patient.name,
                    selected: patient.id == selectedPatientId,
                    onTap: () => widget.onPatientSelected(patient.id),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: widget.onAddPatient,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('新增病人'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _teal,
                    minimumSize: const Size(double.infinity, 44),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: Colors.blueGrey.shade100),
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: '設定',
              onPressed: widget.onSettingsPressed,
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
        ],
      ),
    );
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

class _PatientTile extends StatelessWidget {
  const _PatientTile({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = selected ? const Color(0xFF176B72) : Colors.white;
    final foreground = selected ? Colors.white : const Color(0xFF263238);

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? background : const Color(0xFFE4E9EB),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        dense: true,
        onTap: onTap,
        title: Text(
          name,
          style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
        ),
        trailing: Icon(Icons.person_outline, color: foreground),
      ),
    );
  }
}
