import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/public_urls.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../theme/carsigo_theme.dart';
import 'driver/verification_status_screen.dart';


class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text('Mi perfil', style: TextStyle(fontWeight: FontWeight.w900, color: p.textPrimary, fontSize: 16)),
        centerTitle: true,
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
      ),
      body: profileAsync.when(
        loading: () => Center(child: CircularProgressIndicator(strokeWidth: 3, color: p.cyan)),
        error: (err, _) => Center(child: Text('Error: $err', style: TextStyle(color: Colors.red))),
        data: (profile) {
          if (profile == null) {
            return Center(child: Text('Perfil no disponible', style: TextStyle(color: p.textMuted)));
          }
          return _ProfileContent(profile: profile);
        },
      ),
    );
  }
}

class _ProfileContent extends ConsumerWidget {
  final UserProfile profile;
  const _ProfileContent({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final initials = profile.displayName.isNotEmpty
        ? profile.displayName.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase()
        : '?';
    final roleLabel = profile.role == UserRole.driver ? 'Conductor' : profile.role == UserRole.admin ? 'Admin' : 'Pasajero';
    final roleColor = profile.role == UserRole.driver ? const Color(0xFF22C55E) : p.cyan;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        CircleAvatar(
          radius: 48,
          backgroundColor: p.surfaceLight,
          child: Text(initials, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: p.cyan)),
        ),
        SizedBox(height: 16),
        Text(profile.displayName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: p.textPrimary)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: roleColor.withAlpha(25),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: roleColor.withAlpha(80)),
          ),
          child: Text(roleLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: roleColor)),
        ),
        SizedBox(height: 28),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.border)),
          child: Column(children: [
            _InfoRow(icon: Icons.phone, label: 'Teléfono', value: profile.phone.isNotEmpty ? profile.phone : 'No registrado'),
            Divider(color: p.border, height: 20),
            _InfoRow(icon: Icons.person, label: 'Rol', value: roleLabel),
          ]),
        ),
        const SizedBox(height: 20),
        _VerificationEntry(profile: profile),
        if (profile.role != UserRole.driver && profile.role != UserRole.admin) ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openDriverRequest(context, ref, profile),
              style: OutlinedButton.styleFrom(
                foregroundColor: p.green,
                side: BorderSide(color: p.green, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              icon: const Icon(Icons.directions_car, size: 20),
              label: const Text('Quiero ser conductor'),
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Si quieres manejar, envía tu solicitud aquí. El panel lo revisa '
            'y te activa como conductor.',
            style: TextStyle(color: p.textMuted, fontSize: 11, height: 1.4),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => _signOut(context, ref),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            icon: const Icon(Icons.logout, size: 20),
            label: const Text('Cerrar sesión'),
          ),
        ),
      ]),
    );
  }

  void _signOut(BuildContext context, WidgetRef ref) async {
    final navigator = Navigator.of(context);
    await ref.read(authControllerProvider.notifier).signOut();
    navigator.popUntil((route) => route.isFirst);
  }

  void _openDriverRequest(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) async {
    final p = context.palette;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DriverRequestSheet(profile: profile),
    );
    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Solicitud enviada. Un administrador verificará '
              'tu identidad y antecedentes manualmente.'),
          backgroundColor: p.green,
        ),
      );
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const VerificationStatusScreen(),
        ),
      );
    }
  }
}

class _DriverRequestSheet extends ConsumerStatefulWidget {
  final UserProfile profile;
  const _DriverRequestSheet({required this.profile});

  @override
  ConsumerState<_DriverRequestSheet> createState() => _DriverRequestSheetState();
}

class _DriverRequestSheetState extends ConsumerState<_DriverRequestSheet> {
  CarSiGoPalette get p => context.palette;

  final _plateCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _idCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();
  String _vehicleType = 'moto';
  bool _sending = false;

  // Identity text fields (manual verification by an administrator).
  DateTime? _birthDate;
  DateTime? _idIssueDate;

  // Mandatory legal authorization (Ley 1581 de 2012).
  bool _authorizationAccepted = false;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => launchUrl(
            Uri.parse(kPrivacyPolicyUrl),
            mode: LaunchMode.externalApplication,
          );
  }

  @override
  void dispose() {
    _plateCtrl.dispose();
    _brandCtrl.dispose();
    _modelCtrl.dispose();
    _colorCtrl.dispose();
    _idCtrl.dispose();
    _addressCtrl.dispose();
    _licenseCtrl.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool isBirth}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isBirth
          ? (_birthDate ?? DateTime(now.year - 25))
          : (_idIssueDate ?? now),
      firstDate: DateTime(1940),
      lastDate: now,
      helpText: isBirth ? 'Fecha de nacimiento' : 'Fecha de expedición de la cédula',
    );
    if (picked == null) return;
    setState(() {
      if (isBirth) {
        _birthDate = picked;
      } else {
        _idIssueDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    final plate = _plateCtrl.text.trim().toUpperCase();
    final brand = _brandCtrl.text.trim();
    final model = _modelCtrl.text.trim();
    final color = _colorCtrl.text.trim();
    final idNumber = _idCtrl.text.trim();
    final address = _addressCtrl.text.trim();
    final license = _licenseCtrl.text.trim();

    String? firstMissing;
    if (idNumber.length < 5) firstMissing = 'Escribe el número de tu cédula';
    if (_birthDate == null) firstMissing = 'Selecciona tu fecha de nacimiento';
    if (_idIssueDate == null) firstMissing = 'Selecciona la fecha de expedición de tu cédula';
    if (address.isEmpty) firstMissing = 'Escribe tu dirección de residencia';
    if (license.isEmpty) firstMissing = 'Escribe el número de tu licencia de conducción';
    if (plate.length < 3) firstMissing = 'Escribe la placa de tu vehículo';
    if (brand.isEmpty) firstMissing = 'Escribe la marca de tu vehículo';
    if (model.isEmpty) firstMissing = 'Escribe el modelo de tu vehículo';
    if (color.isEmpty) firstMissing = 'Escribe el color de tu vehículo';
    if (!_authorizationAccepted) {
      firstMissing = 'Debes aceptar la autorización de tratamiento de datos';
    }
    if (firstMissing != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firstMissing)),
      );
      return;
    }
    setState(() => _sending = true);

    final authService = ref.read(authServiceProvider);
    final user = authService.currentUser;
    var ok = false;
    if (user != null) {
      try {
        await authService.createDriverApplication(
          userId: user.uid,
          fullName: widget.profile.displayName,
          email: user.email ?? '',
          phone: widget.profile.phone,
          idNumber: idNumber,
          vehicleType: _vehicleType,
          plate: plate,
          brand: brand,
          model: model,
          color: color,
          birthDate: _fmtDate(_birthDate!),
          idIssueDate: _fmtDate(_idIssueDate!),
          address: address,
          licenseNumber: license,
        );
        ok = true;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al enviar: $e')),
          );
        }
      }
    }
    if (mounted) {
      setState(() => _sending = false);
      Navigator.of(context).pop(ok);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Quiero ser conductor',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 18, fontWeight: FontWeight.w800, color: p.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Completa tus datos de texto. Un administrador verificará tu '
              'identidad y antecedentes manualmente antes de activarte.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: p.textMuted, height: 1.4),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _vehicleType,
              decoration: _fieldDecoration('Tipo de vehículo', Icons.directions_car),
              items: const [
                DropdownMenuItem(value: 'moto', child: Text('Moto')),
                DropdownMenuItem(value: 'car', child: Text('Automóvil')),
              ],
              onChanged: (v) => setState(() => _vehicleType = v ?? 'moto'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _idCtrl,
              keyboardType: TextInputType.number,
              decoration: _fieldDecoration('Número de cédula', Icons.badge_outlined),
            ),
            const SizedBox(height: 14),
            _dateField(
              label: 'Fecha de nacimiento',
              value: _birthDate,
              onTap: () => _pickDate(isBirth: true),
            ),
            const SizedBox(height: 14),
            _dateField(
              label: 'Fecha de expedición de la cédula',
              value: _idIssueDate,
              onTap: () => _pickDate(isBirth: false),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _addressCtrl,
              decoration: _fieldDecoration('Dirección de residencia', Icons.home_outlined),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _licenseCtrl,
              decoration: _fieldDecoration('Número de licencia de conducción', Icons.card_membership_outlined),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _plateCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: _fieldDecoration('Placa del vehículo', Icons.pin_outlined),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _brandCtrl,
              decoration: _fieldDecoration('Marca', Icons.build_outlined),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _modelCtrl,
              keyboardType: TextInputType.number,
              decoration: _fieldDecoration('Modelo (año)', Icons.calendar_today_outlined),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _colorCtrl,
              decoration: _fieldDecoration('Color', Icons.palette_outlined),
            ),
            const SizedBox(height: 20),
            // Mandatory legal authorization with a link to the public policy.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _authorizationAccepted,
                  activeColor: p.green,
                  onChanged: _sending
                      ? null
                      : (v) => setState(() => _authorizationAccepted = v ?? false),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 11.5, color: p.textSecondary, height: 1.45),
                        children: [
                          const TextSpan(
                            text:
                                'Autorizo a CarSiGo a consultar mis datos de identidad y '
                                'antecedentes en las bases de datos públicas del Estado '
                                'colombiano (Registraduría, Policía Nacional, Procuraduría y '
                                'Contraloría) para verificar mi idoneidad como conductor. '
                                'He leído y acepto la ',
                          ),
                          TextSpan(
                            text: 'Política de Privacidad',
                            style: TextStyle(
                              color: p.cyan,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: _privacyRecognizer,
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _sending ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: p.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, size: 18),
                label: Text(_sending ? 'Enviando…' : 'Enviar solicitud'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _sending ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: _fieldDecoration(label, Icons.event_outlined),
        child: Text(
          value == null ? 'Seleccionar fecha' : _fmtDate(value),
          style: TextStyle(
            fontSize: 14,
            color: value == null ? p.textMuted : p.textPrimary,
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: p.surfaceLight,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(children: [
      Icon(icon, color: p.textMuted, size: 20),
      SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: p.textMuted, fontSize: 11)),
        Text(value, style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
      ])),
    ]);
  }
}

/// Entry point to the verification status screen. Visible for drivers and
/// for any user who already submitted a driver application.
class _VerificationEntry extends StatelessWidget {
  final UserProfile profile;
  const _VerificationEntry({required this.profile});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (profile.role == UserRole.driver) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: _button(context, p),
      );
    }
    return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('driver_applications')
          .where('user_id', isEqualTo: profile.id)
          .orderBy('created_at', descending: true)
          .limit(1)
          .get(),
      builder: (context, snap) {
        final hasApplication =
            snap.hasData && snap.data!.docs.isNotEmpty;
        if (!hasApplication) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: _button(context, p),
        );
      },
    );
  }

  Widget _button(BuildContext context, CarSiGoPalette p) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const VerificationStatusScreen(),
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: p.cyan,
          side: BorderSide(color: p.cyan, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        icon: const Icon(Icons.verified_user_outlined, size: 20),
        label: const Text('Estado de verificación'),
      ),
    );
  }
}
