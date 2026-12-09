import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Pemilih status kehadiran 2x2 (Hadir, Izin, Sakit, Alpa).
/// Menggunakan Container biasa (tanpa animasi implicit; animasi UAS fokus pada
/// Explicit Splash Screen dan Hero Avatar).
class StatusStampSelector extends StatelessWidget {
  const StatusStampSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final statuses = AppTheme.statuses;
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildItem(statuses[0])),
            const SizedBox(width: 10),
            Expanded(child: _buildItem(statuses[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildItem(statuses[2])),
            const SizedBox(width: 10),
            Expanded(child: _buildItem(statuses[3])),
          ],
        ),
      ],
    );
  }

  Widget _buildItem(String status) {
    return StatusStamp(
      status: status,
      isSelected: status.toUpperCase() == selected.toUpperCase(),
      onTap: () => onChanged(status),
    );
  }
}

class StatusStamp extends StatelessWidget {
  const StatusStamp({
    super.key,
    required this.status,
    required this.isSelected,
    required this.onTap,
  });

  final String status;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.statusColor(status);
    final bg = AppTheme.statusBackground(status);

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Status $status',
      child: InkWell(
        key: ValueKey('stamp_$status'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: isSelected ? color : bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? color : color.withValues(alpha: 0.2),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                AppTheme.statusIcon(status),
                size: 18,
                color: isSelected ? Colors.white : color,
              ),
              const SizedBox(width: 8),
              Text(
                status,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
