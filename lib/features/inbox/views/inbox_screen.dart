import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../bloc/inbox_bloc.dart';
import '../bloc/inbox_event.dart';
import '../bloc/inbox_state.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.navInbox,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: BlocConsumer<InboxBloc, InboxState>(
      listener: (context, state) {
        if (state is InboxActionSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: state.isApproved ? const Color(0xFF03DAC6) : const Color(0xFFCF6679),
              duration: const Duration(seconds: 4),
            ),
          );
        } else if (state is InboxError) {
          debugPrint('InboxError: ${state.message}');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xFFCF6679),
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is InboxLoading) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFBB86FC)));
        }

        if (state is InboxLoaded) {
          final requests = state.requests;

          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 64, color: Colors.white.withValues(alpha: 0.2)),
                  const SizedBox(height: 16),
                  Text(
                    l10n.noNewRequests,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final request = requests[index];
              final dateStr = request.preferredDate != null
                  ? DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(request.preferredDate!)
                  : l10n.notSpecified;

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            request.customerName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFBB86FC).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${l10n.preferredDate}: $dateStr',
                            style: const TextStyle(
                              color: Color(0xFFBB86FC),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (request.customerPhone != null || request.customerEmail != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        [request.customerPhone, request.customerEmail].where((e) => e != null && e.isNotEmpty).join(' • '),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      l10n.tattooDescription,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request.tattooDescription,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            context.read<InboxBloc>().add(DeclineRequest(request.id!));
                          },
                          icon: const Icon(Icons.close, color: Color(0xFFCF6679)),
                          label: Text(l10n.decline, style: const TextStyle(color: Color(0xFFCF6679))),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            backgroundColor: const Color(0xFFCF6679).withValues(alpha: 0.1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () {
                            context.read<InboxBloc>().add(ApproveRequest(request));
                          },
                          icon: const Icon(Icons.check, color: Colors.black),
                          label: Text(l10n.approve, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF03DAC6),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        }

        return const SizedBox.shrink();
      },
      ),
    );
  }
}
