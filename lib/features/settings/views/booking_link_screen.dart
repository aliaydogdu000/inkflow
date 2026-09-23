import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';

/// Hangi kanaldan paylaşıldığını işaretleyen etiketler.
///
/// `src` değeri booking sayfasına query parametresi olarak gidiyor ve
/// `appointment_requests.source`'a yazılıyor. Amaç ölçüm: linki Instagram
/// biyografisine, WhatsApp'a ve QR koda koyuyoruz ama hangisinin gerçekten
/// talep getirdiği bilinmiyordu.
enum BookingChannel {
  general(null),
  instagram('instagram'),
  whatsapp('whatsapp'),
  qr('qr');

  const BookingChannel(this.src);

  final String? src;
}

/// Stüdyonun public booking linkini paylaşmaya hazır hâlde gösterir.
///
/// Link zaten vardı ama stüdyonun onu Instagram biyografisine koyması için
/// uygulamadan kopyalayıp başka bir yere yapıştırması gerekiyordu. QR kod ise
/// yüz yüze paylaşımı (dükkânda, kartvizitte) tek adıma indiriyor.
class BookingLinkScreen extends StatefulWidget {
  final String url;
  final String studioName;

  const BookingLinkScreen({
    super.key,
    required this.url,
    required this.studioName,
  });

  @override
  State<BookingLinkScreen> createState() => _BookingLinkScreenState();
}

class _BookingLinkScreenState extends State<BookingLinkScreen> {
  BookingChannel _channel = BookingChannel.general;

  /// QR seçiliyken kodun kendisi de etiketli olmalı — kod dükkânda okutuluyor,
  /// yani ayrı bir kanal.
  String get _taggedUrl {
    final src = _channel.src;
    if (src == null) return widget.url;
    final separator = widget.url.contains('?') ? '&' : '?';
    return '${widget.url}$separator' 'src=$src';
  }

  String _channelLabel(BookingChannel channel, AppLocalizations l10n) {
    switch (channel) {
      case BookingChannel.general:
        return l10n.bookingChannelGeneral;
      case BookingChannel.instagram:
        return l10n.bookingChannelInstagram;
      case BookingChannel.whatsapp:
        return l10n.bookingChannelWhatsapp;
      case BookingChannel.qr:
        return l10n.bookingChannelQr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsBookingLink)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.bookingLinkExplain,
              style: TextStyle(color: colors.onSurfaceAt(0.6), height: 1.5),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.bookingChannelPrompt,
              style: TextStyle(
                  fontSize: 13,
                  color: colors.onSurfaceAt(0.5),
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: BookingChannel.values.map((channel) {
                final selected = channel == _channel;
                return ChoiceChip(
                  label: Text(_channelLabel(channel, l10n)),
                  selected: selected,
                  onSelected: (_) => setState(() => _channel = channel),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  // QR okuyucular koyu zeminde zorlanıyor; kod her temada
                  // beyaz üzerinde duruyor.
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: QrImageView(
                  data: _taggedUrl,
                  version: QrVersions.auto,
                  size: 220,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Colors.black,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.onSurfaceAt(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.onSurfaceAt(0.08)),
              ),
              child: SelectableText(
                _taggedUrl,
                style: TextStyle(color: colors.onSurface, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _copy(context, l10n),
              icon: const Icon(Icons.copy_rounded),
              label: Text(l10n.bookingLinkCopyForBio),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _share(l10n),
              icon: const Icon(Icons.ios_share_rounded),
              label: Text(l10n.bookingLinkShare),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, AppLocalizations l10n) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _taggedUrl));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.settingsBookingLinkCopied)));
  }

  Future<void> _share(AppLocalizations l10n) async {
    await SharePlus.instance.share(
      ShareParams(text: l10n.bookingLinkShareText(widget.studioName, _taggedUrl)),
    );
  }
}
