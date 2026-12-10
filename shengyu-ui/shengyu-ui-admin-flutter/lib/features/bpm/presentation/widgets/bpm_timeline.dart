import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';

class BpmTimeline extends StatelessWidget {
  const BpmTimeline({
    super.key,
    required this.records,
  });

  final List<BpmHistoryRecord> records;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('暂无审批流转记录', style: TextStyle(color: Colors.grey)),
      );
    }

    return Column(
      children: List.generate(records.length, (index) {
        final item = records[index];
        final isLast = index == records.length - 1;
        final color = _statusColor(item.status);
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: Colors.grey.shade300,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.nodeName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (item.actionName != null && item.actionName!.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                item.actionName!,
                                style: TextStyle(fontSize: 11, color: color),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (item.operatorName != null && item.operatorName!.isNotEmpty)
                            Text(
                              item.operatorName!,
                              style: const TextStyle(fontSize: 12, color: Colors.black87),
                            ),
                          if (item.operateTime != null && item.operateTime!.isNotEmpty) ...[
                            const Spacer(),
                            Text(
                              item.operateTime!,
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ],
                      ),
                      if (item.opinion != null && item.opinion!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.opinion!,
                            style: const TextStyle(fontSize: 12, color: Colors.black87),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Color _statusColor(int? status) {
    return switch (status) {
      1 => const Color(0xFF2BC98F),
      2 => const Color(0xFFE5484D),
      0 => const Color(0xFFFF8F2C),
      _ => const Color(0xFF4F7CFF),
    };
  }
}
