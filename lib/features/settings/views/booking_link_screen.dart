import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';

/// Stüdyonun public booking linkini paylaşmaya hazır hâlde gösterir.
///
/// Bu ekranın tek amacı sürtünmeyi azaltmak: link zaten vardı ama stüdyonun
/// onu Instagram bio'suna koyması için önce uygulamadan kopyalayıp başka bir
/// yere yapıştırması gerekiyordu. QR kod ise yüz yüze paylaşımı (dükkânda,
/// kartvizitte) tek adıma indiriyor.
class BookingLinkScreen extends StatelessWidget {
  final String url;
  final String studioName;

  const BookingLinkScreen({
    super.key,
    required this.url,
    required this.studioName,
  });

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
                  data: url,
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
                url,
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
    await Clipboard.setData(ClipboardData(text: url));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.settingsBookingLinkCopied)));
  }

  Future<void> _share(AppLocalizations l10n) async {
    await SharePlus.instance.share(
      ShareParams(text: l10n.bookingLinkShareText(studioName, url)),
    );
  }
}
