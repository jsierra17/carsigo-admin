import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/public_urls.dart';
import '../../providers/auth_provider.dart';
import '../../theme/carsigo_theme.dart';

/// Verification status screen for driver applicants.
///
/// Reads the latest `driver_applications` document of the current user in
/// REAL TIME (snapshots) and renders the manual-verification state:
/// - pending:  under review by an administrator.
/// - verified: account approved.
/// - rejected: shows `verificationNotes` and a link to the public contact page.
class VerificationStatusScreen extends ConsumerWidget {
  const VerificationStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(
          'Estado de verificación',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: p.textPrimary,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
      ),
      body: user == null
          ? Center(
              child: Text(
                'Inicia sesión para ver tu estado',
                style: TextStyle(color: p.textMuted),
              ),
            )
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('driver_applications')
                  .where('user_id', isEqualTo: user.uid)
                  .orderBy('created_at', descending: true)
                  .limit(1)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: p.cyan,
                    ),
                  );
                }
                if (snap.hasError) {
                  return _MessageCard(
                    icon: Icons.error_outline,
                    color: p.red,
                    title: 'No se pudo cargar tu estado',
                    message: '${snap.error}',
                  );
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return _MessageCard(
                    icon: Icons.description_outlined,
                    color: p.textMuted,
                    title: 'Sin solicitud',
                    message:
                        'Aún no has enviado una solicitud de conductor. '
                        'Hazlo desde "Mi perfil" > "Quiero ser conductor".',
                  );
                }
                final data = docs.first.data();
                // Legacy documents may lack verificationStatus: treat as pending.
                final status =
                    (data['verificationStatus'] as String?) ?? 'pending';
                final notes = (data['verificationNotes'] as String?) ?? '';

                switch (status) {
                  case 'verified':
                    return _MessageCard(
                      icon: Icons.verified_user,
                      color: p.green,
                      title: '¡Bienvenido a CarSiGo!',
                      message: 'Tu cuenta ha sido verificada.',
                    );
                  case 'rejected':
                    return _MessageCard(
                      icon: Icons.cancel_outlined,
                      color: p.red,
                      title: 'No pudimos verificar tu solicitud',
                      message: notes.isNotEmpty
                          ? 'Motivo: $notes'
                          : 'Contacta con nosotros para más información.',
                      actionLabel: 'Ir a la página de contacto',
                      onAction: () => _openUrl(kPublicContactUrl),
                    );
                  default:
                    return _MessageCard(
                      icon: Icons.hourglass_top_rounded,
                      color: p.orange,
                      title: 'Tu solicitud está en revisión',
                      message: 'Te contactaremos pronto.',
                    );
                }
              },
            ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _MessageCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withAlpha(90)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withAlpha(25),
                ),
                child: Icon(icon, size: 44, color: color),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: p.textSecondary,
                  height: 1.5,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: onAction,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.cyan,
                      side: BorderSide(color: p.cyan),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(actionLabel!),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Este estado se actualiza en tiempo real',
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
