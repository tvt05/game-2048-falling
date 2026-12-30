import 'package:flutter/material.dart';

import '../game/game_constants.dart';
import '../services/settings_service.dart';

class SettingsDialog extends StatefulWidget {
  final GameSettings initialSettings;
  final ValueChanged<GameSettings> onSettingsChanged;
  final VoidCallback onNewGame;

  const SettingsDialog({
    super.key,
    required this.initialSettings,
    required this.onSettingsChanged,
    required this.onNewGame,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late GameSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  void _update(GameSettings next) {
    setState(() => _settings = next);
    widget.onSettingsChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: kPageBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8F7A66),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.settings_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'CÀI ĐẶT',
                      style: TextStyle(
                        color: kDarkTextColor,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: kDarkTextColor),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildToggleTile(
                icon: Icons.vibration_rounded,
                iconBg: const Color(0xFFF65E3B),
                title: 'Phản hồi rung',
                subtitle: 'Rung thiết bị & màn hình khi gộp khối lớn',
                value: _settings.vibrationEnabled,
                onChanged: (v) =>
                    _update(_settings.copyWith(vibrationEnabled: v)),
              ),
              const SizedBox(height: 10),
              _buildToggleTile(
                icon: Icons.music_note_rounded,
                iconBg: const Color(0xFFEDC22E),
                title: 'Nhạc nền (Background)',
                subtitle: 'Phát nhạc nền nhẹ nhàng khi chơi',
                value: _settings.bgmEnabled,
                onChanged: (v) => _update(_settings.copyWith(bgmEnabled: v)),
              ),
              const SizedBox(height: 10),
              _buildToggleTile(
                icon: Icons.volume_up_rounded,
                iconBg: const Color(0xFF5C9EAD),
                title: 'Âm thanh (Game play)',
                subtitle: 'Hiệu ứng âm thanh khi thả, gộp khối & hỗ trợ',
                value: _settings.sfxEnabled,
                onChanged: (v) => _update(_settings.copyWith(sfxEnabled: v)),
              ),
              const SizedBox(height: 10),
              _buildToggleTile(
                icon: Icons.speed_rounded,
                iconBg: const Color(0xFF81B29A),
                title: 'Tăng tốc độ theo level',
                subtitle: 'Khối rơi nhanh dần khi lên cấp hoặc đạt ô lớn',
                value: _settings.speedScalingEnabled,
                onChanged: (v) =>
                    _update(_settings.copyWith(speedScalingEnabled: v)),
              ),
              const SizedBox(height: 10),
              _buildToggleTile(
                icon: Icons.local_fire_department_rounded,
                iconBg: const Color(0xFFE63946),
                title: 'Chế độ khó (Hard Mode)',
                subtitle: 'Tăng mạnh tốc độ rơi của khối sau mỗi level',
                value: _settings.hardModeEnabled,
                onChanged: (v) =>
                    _update(_settings.copyWith(hardModeEnabled: v)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onNewGame();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kDarkTextColor,
                        side: const BorderSide(color: Color(0xFFBBADA0)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text(
                        'Ván mới',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8F7A66),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Đóng',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF2ECE1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: kDarkTextColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: kDarkTextColor.withValues(alpha: 0.68),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: const Color(0xFF8F7A66),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
