import 'package:flutter/material.dart';

class DoctorCallDialog extends StatefulWidget {
  const DoctorCallDialog({super.key});

  @override
  State<DoctorCallDialog> createState() => _DoctorCallDialogState();
}

class _DoctorCallDialogState extends State<DoctorCallDialog> {
  static const _roles = <(String, String)>[
    ('resident', '住院醫師'),
    ('chief', '總醫師'),
    ('attending', '主治醫師'),
    ('anesthesiologist', '麻醉科醫師'),
    ('emergencyTeam', '急救小組'),
    ('other', '其他'),
  ];

  final Map<String, TextEditingController> _controllers = {};
  final Map<String, DateTime> _times = {};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String section, String role) {
    return _controllers.putIfAbsent(
      '$section-$role',
      TextEditingController.new,
    );
  }

  void _confirm() {
    Map<String, Map<String, Map<String, String>>> buildEntries() {
      final entries = <String, Map<String, Map<String, String>>>{};
      for (final section in ['call', 'arrive']) {
        final roleEntries = <String, Map<String, String>>{};
        for (final (role, _) in _roles) {
          final value = _controller(section, role).text.trim();
          final time = _times['$section-$role'];
          if (value.isEmpty && time == null) continue;
          roleEntries[role] = {
            'value': value.isEmpty ? '1' : value,
            if (time != null) 'time': time.toIso8601String(),
          };
        }
        entries[section == 'call' ? 'calls' : 'arrivals'] = roleEntries;
      }
      return entries;
    }

    Navigator.of(context).pop(buildEntries());
  }

  String _formatTime(DateTime time) =>
      '${time.year}/${time.month.toString().padLeft(2, '0')}/'
      '${time.day.toString().padLeft(2, '0')} '
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}:'
      '${time.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFEFE8F1),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960, maxHeight: 700),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '呼叫醫師紀錄',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 600) {
                      return SingleChildScrollView(
                        child: Column(
                          children: [
                            _buildSection('呼叫醫師', 'call'),
                            const SizedBox(height: 12),
                            _buildSection('醫師到達', 'arrive'),
                          ],
                        ),
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildSection('呼叫醫師', 'call')),
                        const SizedBox(width: 20),
                        Expanded(child: _buildSection('醫師到達', 'arrive')),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('doctor-call-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    key: const ValueKey('doctor-call-confirm'),
                    onPressed: _confirm,
                    child: const Text('確定'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, String section) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18)),
        const Divider(),
        for (final (role, label) in _roles)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: ValueKey('doctor-call-$section-$role'),
                        controller: _controller(section, role),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: label,
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('doctor-call-clock-$section-$role'),
                      tooltip: '記錄時間',
                      onPressed: () {
                        setState(() {
                          _times['$section-$role'] = DateTime.now();
                        });
                      },
                      icon: const Icon(Icons.access_time),
                    ),
                  ],
                ),
                if (_times['$section-$role'] case final time?)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, top: 2),
                      child: Text(
                        '時間: ${_formatTime(time)}',
                        key: ValueKey('doctor-call-time-$section-$role'),
                        style: const TextStyle(
                          color: Color(0xFF8A858D),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
