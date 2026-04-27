import 'package:flutter/material.dart';
import 'package:proyecto_final_2dam/services/auth_services.dart';
import 'package:proyecto_final_2dam/services/user_services.dart';

import '../models/user.dart';
import '../services/admin_user_creation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/user_card.dart';

enum UserFilter { all, admins, users }

class GestionUsuariosScreen extends StatefulWidget {
  const GestionUsuariosScreen({super.key});

  @override
  State<GestionUsuariosScreen> createState() => _GestionUsuariosScreenState();
}

class _GestionUsuariosScreenState extends State<GestionUsuariosScreen> {
  final TextEditingController _searchController = TextEditingController();

  UserFilter _selectedFilter = UserFilter.all;
  bool _isAdmin = false;
  bool _loadingPermissions = true;
  String? _currentUid;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    final currentUid = obtenerUidActual();
    final currentRole = await getRolUsuarioActual();

    if (!mounted) {
      return;
    }

    setState(() {
      _currentUid = currentUid;
      _isAdmin = currentRole == UserRole.admin.value;
      _loadingPermissions = false;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AppUser> _applyFilters(List<AppUser> users) {
    final query = _searchController.text.trim().toLowerCase();

    return users.where((user) {
      final matchesFilter = switch (_selectedFilter) {
        UserFilter.all => true,
        UserFilter.admins => user.role == UserRole.admin,
        UserFilter.users => user.role == UserRole.user,
      };

      final matchesQuery =
          query.isEmpty ||
          user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query);

      return matchesFilter && matchesQuery;
    }).toList();
  }

  bool _canDeleteUser(AppUser user) {
    if (!_isAdmin) {
      return false;
    }

    if (user.uid == _currentUid) {
      return false;
    }

    if (user.isAdmin) {
      return false;
    }

    return true;
  }

  Future<void> _showCreateUserSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    var isAdmin = false;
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
                child: Form(
                  key: formKey,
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
                          'Nuevo usuario',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Introduce el nombre completo.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                          ),
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            if (email.isEmpty || !email.contains('@')) {
                              return 'Introduce un email válido.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Contraseña temporal',
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().length < 6) {
                              return 'La contraseña debe tener al menos 6 caracteres.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceMuted,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Rol administrador',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Acceso completo al sistema',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: isAdmin,
                                activeColor: AppTheme.primary,
                                onChanged: (value) {
                                  setModalState(() => isAdmin = value);
                                },
                              ),
                            ],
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
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }

                                    setModalState(() => isSaving = true);

                                    final result =
                                        await registerUserForAdminPanel(
                                          email: emailController.text.trim(),
                                          password: passwordController.text,
                                        );

                                    if (result.uid == null) {
                                      if (!context.mounted) {
                                        return;
                                      }
                                      setModalState(() => isSaving = false);
                                      _showSnackBar(
                                        result.errorMessage ??
                                            'No se pudo crear el usuario.',
                                      );
                                      return;
                                    }

                                    await insertUsuario(
                                      result.uid!,
                                      nameController.text.trim(),
                                      emailController.text.trim(),
                                      rol: isAdmin
                                          ? UserRole.admin.value
                                          : UserRole.user.value,
                                    );

                                    if (!context.mounted) {
                                      return;
                                    }

                                    Navigator.of(context).pop();
                                    _showSnackBar('Usuario creado correctamente.');
                                  },
                            child: Text(
                              isSaving ? 'Creando...' : 'Crear usuario',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDeleteDialog(AppUser user) async {
    if (!_canDeleteUser(user)) {
      _showSnackBar('Los administradores no pueden borrar a otro admin.');
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) {
        var isDeleting = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '¿Eliminar usuario?',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: _avatarColor(user),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  user.initials.substring(0, 1),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 28,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                user.name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 24,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                user.email,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Esta acción no se puede deshacer. El usuario perderá el acceso al sistema.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        height: 1.45,
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.dangerMuted,
                          foregroundColor: const Color(0xFFFF675B),
                          side: const BorderSide(
                            color: AppTheme.danger,
                            width: 1.4,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: isDeleting
                            ? null
                            : () async {
                                setDialogState(() => isDeleting = true);
                                await deleteUsuario(user.uid);
                                if (!context.mounted) {
                                  return;
                                }
                                Navigator.of(context).pop();
                                _showSnackBar(
                                  'Usuario eliminado correctamente.',
                                );
                              },
                        child: Text(
                          isDeleting ? 'Eliminando...' : 'Eliminar usuario',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textSecondary,
                          side: const BorderSide(color: Colors.transparent),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: isDeleting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingPermissions) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Usuarios')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Solo los administradores pueden gestionar usuarios.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 92,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => Navigator.of(context).pop(),
            child: const Row(
              children: [
                SizedBox(width: 4),
                Icon(
                  Icons.chevron_left_rounded,
                  size: 28,
                  color: AppTheme.textPrimary,
                ),
                Flexible(
                  child: Text(
                    'Perfil',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        title: const Text('Usuarios'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primaryDark,
        foregroundColor: Colors.white,
        onPressed: _showCreateUserSheet,
        child: const Icon(Icons.add_rounded),
      ),
      body: SafeArea(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: getUsuarios(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.active &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No se pudieron cargar los usuarios.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              );
            }

            final users =
                (snapshot.data ?? const [])
                    .map(AppUser.fromMap)
                    .toList()
                  ..sort(
                    (a, b) => a.name.toLowerCase().compareTo(
                      b.name.toLowerCase(),
                    ),
                  );

            final filteredUsers = _applyFilters(users);
            final adminCount = users.where((user) => user.isAdmin).length;
            final userCount = users.length - adminCount;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _SummaryCard(
                        value: users.length.toString(),
                        label: 'Total',
                      ),
                      const SizedBox(width: 12),
                      _SummaryCard(
                        value: adminCount.toString(),
                        label: 'Admins',
                      ),
                      const SizedBox(width: 12),
                      _SummaryCard(
                        value: userCount.toString(),
                        label: 'Usuarios',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _FilterChipButton(
                        label: 'Todos',
                        selected: _selectedFilter == UserFilter.all,
                        onTap: () => setState(() => _selectedFilter = UserFilter.all),
                      ),
                      _FilterChipButton(
                        label: 'Admins',
                        selected: _selectedFilter == UserFilter.admins,
                        onTap: () =>
                            setState(() => _selectedFilter = UserFilter.admins),
                      ),
                      _FilterChipButton(
                        label: 'Usuarios',
                        selected: _selectedFilter == UserFilter.users,
                        onTap: () => setState(() => _selectedFilter = UserFilter.users),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Buscar usuario...',
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (filteredUsers.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: const Text(
                        'No hay usuarios que coincidan con la búsqueda.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ),
                  for (final user in filteredUsers)
                    UserCard(
                      user: user,
                      onDelete: _canDeleteUser(user)
                          ? () => _showDeleteDialog(user)
                          : null,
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryDark : AppTheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppTheme.primaryDark : AppTheme.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}
