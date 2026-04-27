import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:proyecto_final_2dam/services/auth_services.dart';
import 'package:proyecto_final_2dam/services/user_services.dart';
import 'package:proyecto_final_2dam/services/zonas_services.dart';

import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/action_tile.dart';
import '../widgets/stat_card.dart';
import 'gestion_usuarios_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<AppUser> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadCurrentUser();
  }

  Future<AppUser> _loadCurrentUser() async {
    final currentUid = obtenerUidActual();
    if (currentUid == null) {
      throw Exception('No hay un usuario autenticado.');
    }

    final userDoc =
        await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(currentUid)
            .get();
    final baseData = await getUsuarioPorId(currentUid);

    if (baseData == null && !userDoc.exists) {
      throw Exception('No se encontró el perfil del usuario.');
    }

    return AppUser.fromMap({
      ...?baseData,
      ...?userDoc.data(),
      'uid': currentUid,
    });
  }

  Future<void> _refreshProfile() async {
    setState(() {
      _profileFuture = _loadCurrentUser();
    });
    await _profileFuture;
  }

  Future<void> _showEditProfileSheet(AppUser user) async {
    final nameController = TextEditingController(text: user.name);
    var isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                bottom: MediaQuery.of(context).viewInsets.bottom + 14,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 48,
                          height: 5,
                          decoration: BoxDecoration(
                            color: AppTheme.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Editar perfil',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre completo',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: TextEditingController(text: user.email),
                        enabled: false,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: TextEditingController(text: user.role.label),
                        enabled: false,
                        decoration: const InputDecoration(
                          labelText: 'Rol',
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryDark,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final nuevoNombre =
                                      nameController.text.trim();
                                  if (nuevoNombre.isEmpty) {
                                    _showSnackBar(
                                      'El nombre no puede estar vacío.',
                                    );
                                    return;
                                  }

                                  setModalState(() => isSaving = true);
                                  await actualizarNombre(user.uid, nuevoNombre);
                                  if (!context.mounted) {
                                    return;
                                  }
                                  Navigator.of(context).pop();
                                  await _refreshProfile();
                                  _showSnackBar('Perfil actualizado.');
                                },
                          child: Text(
                            isSaving ? 'Guardando...' : 'Guardar cambios',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showChangeNameDialog(AppUser user) async {
    final controller = TextEditingController(text: user.name);
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text('Cambiar nombre'),
              content: TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final nuevoNombre = controller.text.trim();
                          if (nuevoNombre.isEmpty) {
                            _showSnackBar('El nombre no puede estar vacío.');
                            return;
                          }

                          setDialogState(() => isSaving = true);
                          await actualizarNombre(user.uid, nuevoNombre);
                          if (!dialogContext.mounted) {
                            return;
                          }
                          Navigator.of(dialogContext).pop();
                          await _refreshProfile();
                          _showSnackBar('Nombre actualizado.');
                        },
                  child: Text(isSaving ? 'Guardando...' : 'Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _signOut() async {
    await cerrarSesion();
    if (!mounted) {
      return;
    }
    _showSnackBar('Sesión cerrada.');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: SafeArea(
        child: FutureBuilder<AppUser>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    snapshot.error?.toString() ??
                        'No se pudo cargar el perfil.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              );
            }

            final user = snapshot.data!;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: _avatarColor(user),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        user.initials.substring(0, 1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      user.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      user.email,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      user.isAdmin ? 'Administrador' : 'Usuario',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: getZonasActivas(),
                    builder: (context, zonesSnapshot) {
                      final zonasActivas = zonesSnapshot.data?.length ?? 0;

                      return Row(
                        children: [
                          StatCard(
                            value: user.alertasGestionadas.toString(),
                            label: 'Alertas gestionadas',
                          ),
                          const SizedBox(width: 14),
                          StatCard(
                            value: zonasActivas.toString(),
                            label: 'Zonas activas',
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'ACCIONES',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ActionTile(
                    title: 'Editar perfil',
                    onTap: () => _showEditProfileSheet(user),
                  ),
                  ActionTile(
                    title: 'Cambiar nombre',
                    onTap: () => _showChangeNameDialog(user),
                  ),
                  if (user.isAdmin)
                    ActionTile(
                      title: 'Gestionar usuarios',
                      subtitle: 'Ver, crear y eliminar',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const GestionUsuariosScreen(),
                          ),
                        );
                      },
                    ),
                  ActionTile(
                    title: 'Cerrar sesión',
                    onTap: _signOut,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

Color _avatarColor(AppUser user) {
  final palette = <Color>[
    AppTheme.primary,
    const Color(0xFF1E8E5A),
    const Color(0xFFB87411),
    const Color(0xFFB3342B),
    const Color(0xFF0E7490),
  ];

  return palette[user.colorSeed % palette.length];
}
