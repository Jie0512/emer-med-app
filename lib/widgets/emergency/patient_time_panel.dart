import 'package:flutter/material.dart';

class PatientTimePanel extends StatelessWidget {
  const PatientTimePanel({
    super.key,
    this.compact = false,
    this.onSettingsPressed,
  });

  final bool compact;
  final VoidCallback? onSettingsPressed;

  static const _patients = ['病人 01', '病人 02', '病人 03'];
  static const _teal = Color(0xFF176B72);

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.access_time, color: _teal, size: 22),
            const SizedBox(width: 8),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '2026/11/13',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '12:53:28',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            _ScanButton(compact: true),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F2F1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.person_outline, color: _teal, size: 18),
                  SizedBox(width: 6),
                  Text('病人 02', style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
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
          const Text(
            '2026/11/13',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const Text(
            '12:53:28',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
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
                '${_patients.length} 位',
                style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _patients.length; i++) ...[
            _PatientTile(name: _patients[i], selected: i == 1),
            const SizedBox(height: 8),
          ],
          _ScanButton(),
          const Spacer(),
          Divider(color: Colors.blueGrey.shade100),
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: '設定',
              onPressed: onSettingsPressed,
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientTile extends StatelessWidget {
  const _PatientTile({required this.name, required this.selected});

  final String name;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final background = selected ? const Color(0xFF176B72) : Colors.white;
    final foreground = selected ? Colors.white : const Color(0xFF263238);

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? background : const Color(0xFFE4E9EB),
        ),
      ),
      child: ListTile(
        dense: true,
        title: Text(
          name,
          style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
        ),
        trailing: Icon(Icons.person_outline, color: foreground),
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFF176B72),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFF176B72),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.qr_code_scanner, color: Colors.white, size: 19),
          SizedBox(width: 8),
          Text(
            '掃描 / 新增病人',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
