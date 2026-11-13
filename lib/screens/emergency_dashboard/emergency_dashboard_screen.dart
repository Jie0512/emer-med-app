import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';
import '../../screens/settings/settings_screen.dart';
import '../../widgets/emergency/emergency_action_panel.dart';
import '../../widgets/emergency/emergency_history_panel.dart';
import '../../widgets/emergency/patient_time_panel.dart';

class EmergencyDashboardScreen extends StatefulWidget {
  const EmergencyDashboardScreen({super.key});

  @override
  State<EmergencyDashboardScreen> createState() =>
      _EmergencyDashboardScreenState();
}

class _EmergencyDashboardScreenState extends State<EmergencyDashboardScreen> {
  static const _dividerColor = Color(0xFFE2E7E9);
  var _actionConfig = const EmergencyActionConfig();

  Future<void> _openSettings() async {
    final updatedConfig = await Navigator.of(context)
        .push<EmergencyActionConfig>(
          MaterialPageRoute<EmergencyActionConfig>(
            builder: (_) => SettingsScreen(initialConfig: _actionConfig),
          ),
        );

    if (updatedConfig != null && mounted) {
      setState(() => _actionConfig = updatedConfig);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 1100) {
              return Row(
                children: [
                  SizedBox(
                    width: 238,
                    child: PatientTimePanel(onSettingsPressed: _openSettings),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: _dividerColor,
                  ),
                  Expanded(child: EmergencyActionPanel(config: _actionConfig)),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: _dividerColor,
                  ),
                  const SizedBox(width: 292, child: EmergencyHistoryPanel()),
                ],
              );
            }

            if (constraints.maxWidth >= 760) {
              return Column(
                children: [
                  SizedBox(
                    height: 104,
                    child: PatientTimePanel(
                      compact: true,
                      onSettingsPressed: _openSettings,
                    ),
                  ),
                  const Divider(height: 1, color: _dividerColor),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: EmergencyActionPanel(config: _actionConfig),
                        ),
                        const VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: _dividerColor,
                        ),
                        const SizedBox(
                          width: 246,
                          child: EmergencyHistoryPanel(),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return Column(
              children: [
                SizedBox(
                  height: 98,
                  child: PatientTimePanel(
                    compact: true,
                    onSettingsPressed: _openSettings,
                  ),
                ),
                const Divider(height: 1, color: _dividerColor),
                Expanded(child: EmergencyActionPanel(config: _actionConfig)),
                const Divider(height: 1, color: _dividerColor),
                const SizedBox(
                  height: 182,
                  child: EmergencyHistoryPanel(compact: true),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
