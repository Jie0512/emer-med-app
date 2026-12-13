import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/emergency_nurse.dart';
import '../../models/emergency_patient.dart';

enum _PatientAction { add, scanBarcode, edit, delete }

enum _NurseAction { scan, edit }

class PatientTimePanel extends StatefulWidget {
  const PatientTimePanel({
    super.key,
    required this.patients,
    required this.selectedPatientId,
    required this.onPatientSelected,
    required this.onAddPatient,
    required this.onScanPatientBarcode,
    required this.onEditPatient,
    required this.onDeletePatient,
    required this.nurse,
    required this.onScanNurse,
    required this.onEditNurse,
    this.compact = false,
    this.onSettingsPressed,
  });

  final List<EmergencyPatient> patients;
  final String selectedPatientId;
  final ValueChanged<String> onPatientSelected;
  final VoidCallback onAddPatient;
  final ValueChanged<EmergencyPatient> onScanPatientBarcode;
  final ValueChanged<EmergencyPatient> onEditPatient;
  final ValueChanged<EmergencyPatient> onDeletePatient;
  final EmergencyNurse? nurse;
  final VoidCallback onScanNurse;
  final ValueChanged<EmergencyNurse> onEditNurse;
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
    final selectedPatient = patients.isEmpty
        ? null
        : patients.firstWhere(
            (patient) => patient.id == selectedPatientId,
            orElse: () => patients.first,
          );

    if (compact) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.badge_outlined, color: _teal, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _nurseLabel(widget.nurse),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _buildNurseMenu(widget.nurse),
              ],
            ),
            const SizedBox(height: 4),
            Row(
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
                          child: Text(patient.displayName),
                        ),
                    ],
                    onChanged: (id) {
                      if (id != null) widget.onPatientSelected(id);
                    },
                  ),
                PopupMenuButton<_PatientAction>(
                  tooltip: '管理病人',
                  onSelected: (action) {
                    switch (action) {
                      case _PatientAction.add:
                        widget.onAddPatient();
                        break;
                      case _PatientAction.scanBarcode:
                        if (selectedPatient != null) {
                          widget.onScanPatientBarcode(selectedPatient);
                        }
                        break;
                      case _PatientAction.edit:
                        if (selectedPatient != null) {
                          widget.onEditPatient(selectedPatient);
                        }
                        break;
                      case _PatientAction.delete:
                        if (selectedPatient != null) {
                          widget.onDeletePatient(selectedPatient);
                        }
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    if (selectedPatient != null) ...[
                      const PopupMenuItem(
                        value: _PatientAction.scanBarcode,
                        child: Text('掃描選取病人條碼'),
                      ),
                      const PopupMenuItem(
                        value: _PatientAction.edit,
                        child: Text('編輯選取病人'),
                      ),
                      const PopupMenuItem(
                        value: _PatientAction.delete,
                        child: Text('刪除選取病人'),
                      ),
                      const PopupMenuDivider(),
                    ],
                    const PopupMenuItem(
                      value: _PatientAction.add,
                      child: Text('新增病人'),
                    ),
                  ],
                  icon: const Icon(Icons.more_vert, color: _teal),
                ),
              ],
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
          Row(
            children: [
              const Icon(Icons.badge_outlined, color: _teal, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _nurseLabel(widget.nurse),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              _buildNurseMenu(widget.nurse),
            ],
          ),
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
                    key: ValueKey('patient-tile-${patient.displayName}'),
                    name: patient.displayName,
                    selected: patient.id == selectedPatientId,
                    onTap: () => widget.onPatientSelected(patient.id),
                    onScanBarcode: () => widget.onScanPatientBarcode(patient),
                    onEdit: () => widget.onEditPatient(patient),
                    onDelete: () => widget.onDeletePatient(patient),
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

  Widget _buildNurseMenu(EmergencyNurse? nurse) {
    return PopupMenuButton<_NurseAction>(
      tooltip: '管理護理人員',
      onSelected: (action) {
        switch (action) {
          case _NurseAction.scan:
            widget.onScanNurse();
            break;
          case _NurseAction.edit:
            if (nurse != null) widget.onEditNurse(nurse);
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: _NurseAction.scan, child: Text('掃描護理師條碼')),
        if (nurse != null)
          const PopupMenuItem(value: _NurseAction.edit, child: Text('補登護理師姓名')),
      ],
      icon: const Icon(Icons.more_vert, color: _teal),
    );
  }

  String _nurseLabel(EmergencyNurse? nurse) {
    if (nurse == null) return '護理人員編號：尚未掃描';
    final name = nurse.name.trim();
    return '護理人員編號：${nurse.barcode}${name.isEmpty ? '' : ' · $name'}';
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

class _PatientTile extends StatelessWidget {
  const _PatientTile({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
    required this.onScanBarcode,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onScanBarcode;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
        trailing: PopupMenuButton<_PatientAction>(
          tooltip: '管理病人',
          onSelected: (action) {
            switch (action) {
              case _PatientAction.add:
                break;
              case _PatientAction.scanBarcode:
                onScanBarcode();
                break;
              case _PatientAction.edit:
                onEdit();
                break;
              case _PatientAction.delete:
                onDelete();
                break;
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _PatientAction.scanBarcode,
              child: Text('掃描病人條碼'),
            ),
            PopupMenuItem(value: _PatientAction.edit, child: Text('編輯')),
            PopupMenuItem(value: _PatientAction.delete, child: Text('刪除')),
          ],
          icon: Icon(Icons.more_vert, color: foreground),
        ),
      ),
    );
  }
}
