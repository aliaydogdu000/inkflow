import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/appointment_request_model.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../../l10n/app_localizations.dart';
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
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext)!;
        final colors = Theme.of(sheetContext).colorScheme;
        return Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          // Material(transparency) per guideline checklist item 9.
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(
                    l10n.requestDetail,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    request.customerName,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                  if (request.customerPhone != null ||
                      request.customerEmail != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      [request.customerPhone, request.customerEmail]
                          .where((e) => e != null && e.isNotEmpty)
                          .join(' • '),
                      style: TextStyle(
                          color: colors.onSurfaceAt(0.6), fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${l10n.preferredDate}: $dateStr',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.tattooDescription,
                    style:
                        TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    request.tattooDescription,
                    style: TextStyle(color: colors.onSurface, fontSize: 15),
                  ),
                  if (request.photoPath != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.appointmentPhoto,
                      style: TextStyle(
                          color: colors.onSurfaceAt(0.5), fontSize: 12),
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
                              color: colors.onSurfaceAt(0.05),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: CircularProgressIndicator(
                                  color: colors.primary, strokeWidth: 2),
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
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(url, fit: BoxFit.contain),
                                ),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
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
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          bloc.add(DeclineRequest(request.id!));
                        },
                        icon: Icon(Icons.close, color: colors.error),
                        label: Text(l10n.decline,
                            style: TextStyle(color: colors.error)),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          backgroundColor: colors.error.withValues(alpha: 0.1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          bloc.add(ApproveRequest(request));
                        },
                        icon: const Icon(Icons.check, color: Colors.black),
                        label: Text(l10n.approve,
                            style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.secondary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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

              return InkWell(
                onTap: () => _showRequestDetail(context, request, dateStr),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.onSurfaceAt(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.onSurfaceAt(0.1)),
                ),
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
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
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
                        // Kanal rozeti: yalnızca link ?src= ile etiketlenmişse
                        // görünüyor, eski talepler ve etiketsiz linkler
                        // olduğu gibi kalıyor.
                        if (request.source != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: colors.secondary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.inboxSourceLabel(request.source!),
                              style: TextStyle(
                                color: colors.secondary,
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
                    Row(
                      children: [
                        Text(
                          l10n.tattooDescription,
                          style: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 12),
                        ),
                        if (request.photoPath != null) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.photo_outlined,
                              size: 14, color: colors.primary),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Clamped on the card — the detail sheet shows it in full.
                    Text(
                      request.tattooDescription,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.onSurface, fontSize: 14),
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
                        spacing: 12,
                        runSpacing: 8,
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
                    ),
                  ],
                ),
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
