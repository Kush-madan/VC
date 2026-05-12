import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/hour_request_provider.dart';
import '../providers/user_provider.dart';
import '../models/hour_request.dart';
import '../core/theme/app_theme.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<HourRequestProvider>().fetchHourRequests(),
          ),
        ],
      ),
      body: Consumer<HourRequestProvider>(
        builder: (context, hourRequestProvider, child) {
          final pendingRequests = hourRequestProvider.pending;

          if (pendingRequests.isEmpty) {
            return const Center(
              child: Text('No pending hour requests.'),
            );
          }

          return ListView.builder(
            itemCount: pendingRequests.length,
            itemBuilder: (context, index) {
              final request = pendingRequests[index];
              return Card(
                margin: const EdgeInsets.all(AppTheme.md),
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Volunteer: ${request.volunteerName} (${request.volunteerEmail})', style: AppTheme.titleMedium),
                      const SizedBox(height: AppTheme.xs),
                      Text('Opportunity: ${request.opportunityTitle}'),
                      Text('Requested Hours: ${request.hoursRequested}'),
                      Text('Event Date: ${request.eventDate.toLocal().toIso8601String().split('T')[0]}'),
                      Text('Notes: ${request.notes.isNotEmpty ? request.notes : 'N/A'}'),
                      const SizedBox(height: AppTheme.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton(
                            onPressed: () => _showApproveDialog(context, request),
                            child: const Text('Approve'),
                          ),
                          const SizedBox(width: AppTheme.sm),
                          OutlinedButton(
                            onPressed: () => _showRejectDialog(context, request),
                            child: const Text('Reject'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showApproveDialog(BuildContext context, HourRequest request) {
    final TextEditingController overrideHoursController = TextEditingController(text: request.hoursRequested.toString());
    final TextEditingController adminNoteController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Approve Hour Request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Volunteer: ${request.volunteerName}'),
              Text('Opportunity: ${request.opportunityTitle}'),
              TextField(
                controller: overrideHoursController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Override Hours (optional)'),
              ),
              TextField(
                controller: adminNoteController,
                decoration: const InputDecoration(labelText: 'Admin Note (optional)'),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final double? overrideHours = double.tryParse(overrideHoursController.text);
                context.read<HourRequestProvider>().approve(
                      request.id,
                      context.read<UserProvider>(),
                      overrideHours: overrideHours,
                      note: adminNoteController.text.isNotEmpty ? adminNoteController.text : null,
                    );
                Navigator.pop(dialogContext);
              },
              child: const Text('Approve'),
            ),
          ],
        );
      },
    );
  }

  void _showRejectDialog(BuildContext context, HourRequest request) {
    final TextEditingController reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Reject Hour Request'),
          content: TextField(
            controller: reasonController,
            decoration: const InputDecoration(labelText: 'Reason for rejection (optional)'),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<HourRequestProvider>().reject(
                      request.id,
                      reason: reasonController.text,
                    );
                Navigator.pop(dialogContext);
              },
              child: const Text('Reject'),
            ),
          ],
        );
      },
    );
  }
}