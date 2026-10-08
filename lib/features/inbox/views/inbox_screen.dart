import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/appointment_request_model.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../appointments/views/change_requests_section.dart';
import '../bloc/inbox_bloc.dart';
import '../bloc/inbox_event.dart';
import '../bloc/inbox_state.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  /// Full request detail: complete description, preferred date, contact and
  /// the tattoo reference photo (short-lived signed URL — private bucket).
  /// Approve/decline from here dispatch the same events as the card buttons.
  void _showRequestDetail(
    BuildContext context,
    AppointmentRequestModel request,
    String dateStr,
  ) {
    final bloc = context.read<InboxBloc>();
    final appointmentRepository = context.read<AppointmentRepository>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext)!;
        final colors = Theme.of(sheetContext).colorScheme;
        final textTheme = Theme.of(sheetContext).textTheme;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          child: SafeArea(
              top: false,
              child: ListView(
                shrinkWrap: true,
                children: [
                  SectionLabel(l10n.requestDetail),
                  const SizedBox(height: 14),
                  Text(
                    request.customerName,
                    style: textTheme.headlineSmall,
                  ),
                  if (request.customerPhone != null ||
                      request.customerEmail != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      [request.customerPhone, request.customerEmail]
                          .where((e) => e != null && e.isNotEmpty)
                          .join(' • '),
                      style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(color: AppColors.of(sheetContext).muted),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusPill(
                      label: '${l10n.preferredDate}: $dateStr',
                      color: colors.onSurface,
                      icon: Icons.event_outlined,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.tattooDescription, style: textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(
                    request.tattooDescription,
                    style: textTheme.bodyLarge,
                  ),
                  if (request.photoPath != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.appointmentPhoto,
                      style: Theme.of(sheetContext).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<String>(
                      future: appointmentRepository
                          .getTattooPhotoUrl(request.photoPath!),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return Container(
                            height: 180,
                            decoration: BoxDecoration(
                              color: AppColors.of(context).tile,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        }
                        final url = snapshot.data!;
                        return GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                              backgroundColor: Colors.transparent,
                              insetPadding: const EdgeInsets.all(16),
                              child: InteractiveViewer(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  child: Image.network(url, fit: BoxFit.contain),
                                ),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            child: Image.network(
                              url,
                              height: 220,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 100,
                                alignment: Alignment.center,
                                child: Icon(Icons.broken_image,
                                    color: colors.onSurfaceAt(0.4)),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            bloc.add(DeclineRequest(request.id!));
                          },
                          icon: const Icon(Icons.close),
                          label: Text(l10n.decline),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            bloc.add(ApproveRequest(request));
                          },
                          icon: const Icon(Icons.check),
                          label: Text(l10n.approve),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          l10n.navInbox),
      ),
      body: Column(
        children: [
          const ChangeRequestsSection(),
          Expanded(child: _buildRequests(context, l10n, colors)),
        ],
      ),
    );
  }

  Widget _buildRequests(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
  ) {
    return BlocConsumer<InboxBloc, InboxState>(
      listener: (context, state) {
        if (state is InboxActionSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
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
          return const Center(child: CircularProgressIndicator());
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
                            Icon(Icons.inbox_outlined, size: 48, color: AppColors.of(context).faint),
                            const SizedBox(height: 16),
                            Text(
                              l10n.noNewRequests,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.of(context).muted),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: requests.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final request = requests[index];
              final dateStr = request.preferredDate != null
                  ? DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(request.preferredDate!)
                  : l10n.notSpecified;

              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                onTap: () => _showRequestDetail(context, request, dateStr),
                child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ad kendi satırında, hapları altında bir Wrap'te.
                    //
                    // Üçü tek bir Row'da dururken taşıyordu: iki hap da sabit
                    // genişlikteydi, yalnızca ad Expanded'dı, dolayısıyla
                    // haplar sığmayınca ad sıfıra iniyor ve satır taşıyordu.
                    // Türkçede "Tercih Edilen Tarih: 24 Eyl 2026" ile
                    // "instagram üzerinden" yan yana 375pt'lik bir telefonda
                    // zaten sınırdaydı — ve `source` 40 karaktere kadar
                    // olabildiği için uzun bir kanal etiketi taşmayı garanti
                    // ediyordu. Wrap hiçbir metin uzunluğunda taşmaz.
                    Text(
                      request.customerName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusPill(
                          label: '${l10n.preferredDate}: $dateStr',
                          color: colors.onSurface,
                          icon: Icons.event_outlined,
                        ),
                        // Kanal rozeti: yalnızca link ?src= ile etiketlenmişse
                        // görünüyor, eski talepler ve etiketsiz linkler
                        // olduğu gibi kalıyor.
                        if (request.source != null)
                          StatusPill(
                            label: l10n.inboxSourceLabel(request.source!),
                            color: AppColors.of(context).muted,
                            outlined: true,
                          ),
                      ],
                    ),
                    if (request.customerPhone != null || request.customerEmail != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        [request.customerPhone, request.customerEmail].where((e) => e != null && e.isNotEmpty).join(' • '),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          l10n.tattooDescription,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (request.photoPath != null) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.photo_outlined,
                              size: 14, color: AppColors.of(context).muted),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Clamped on the card — the detail sheet shows it in full.
                    Text(
                      request.tattooDescription,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    // Wrap, not Row: iki düğme de sabit genişlikte ve dar bir
                    // telefonda ya da büyük yazı tipi ayarında yan yana
                    // sığmıyordu. Bu #6b'den önce de böyleydi. Sığmadıklarında
                    // alt alta geçiyorlar.
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            context.read<InboxBloc>().add(DeclineRequest(request.id!));
                          },
                          icon: const Icon(Icons.close, size: 18),
                          label: Text(l10n.decline),
                        ),
                        ElevatedButton.icon(
                          onPressed: () {
                            context.read<InboxBloc>().add(ApproveRequest(request));
                          },
                          icon: const Icon(Icons.check, size: 18),
                          label: Text(l10n.approve),
                        ),
                        ],
                      ),
                    ),
                  ],
                ),
                ),
                ),
              );
            },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}
