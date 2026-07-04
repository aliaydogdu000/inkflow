import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../bloc/inbox_bloc.dart';
import '../bloc/inbox_event.dart';
import '../bloc/inbox_state.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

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
              backgroundColor: state.isApproved ? colors.secondary : colors.error,
              duration: const Duration(seconds: 4),
            ),
          );
        } else if (state is InboxError) {
          debugPrint('InboxError: ${state.message}');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: colors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is InboxLoading) {
          return Center(child: CircularProgressIndicator(color: colors.primary));
        }

        if (state is InboxLoaded) {
          final requests = state.requests;

          // Pull-to-refresh: public booking requests arrive from outside the
          // app, so the list must be refreshable in place.
          Future<void> refresh() async {
            final bloc = context.read<InboxBloc>();
            bloc.add(const LoadRequests());
            await bloc.stream
                .firstWhere((s) => s is InboxLoaded || s is InboxError);
          }

          if (requests.isEmpty) {
            return RefreshIndicator(
              onRefresh: refresh,
              child: LayoutBuilder(
                builder: (context, constraints) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: constraints.maxHeight,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined, size: 64, color: colors.onSurfaceAt(0.2)),
                            const SizedBox(height: 16),
                            Text(
                              l10n.noNewRequests,
                              style: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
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
                  color: colors.onSurfaceAt(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.onSurfaceAt(0.1)),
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
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${l10n.preferredDate}: $dateStr',
                            style: TextStyle(
                              color: colors.primary,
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
                        style: TextStyle(color: colors.onSurfaceAt(0.6), fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      l10n.tattooDescription,
                      style: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request.tattooDescription,
                      style: TextStyle(color: colors.onSurface, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            context.read<InboxBloc>().add(DeclineRequest(request.id!));
                          },
                          icon: Icon(Icons.close, color: colors.error),
                          label: Text(l10n.decline, style: TextStyle(color: colors.error)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            backgroundColor: colors.error.withValues(alpha: 0.1),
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
                            backgroundColor: colors.secondary,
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
            ),
          );
        }

        return const SizedBox.shrink();
      },
      ),
    );
  }
}
