import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../core/widgets/account_header.dart';
import '../../services/auth_service.dart';
import '../shared/edit_profile_screen.dart';
import '../auth/login_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<bool> _adminCheck;
  bool _signingOut = false;
  final _functions = FirebaseFunctions.instanceFor(region: 'us-central1');

  @override
  void initState() {
    super.initState();
    _adminCheck = _isAdmin();
  }

  Future<bool> _isAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final token = await user.getIdTokenResult();
    return token.claims?['admin'] == true;
  }

  Future<void> _editProfile() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
    if (mounted) setState(() {});
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _createAccount() async {
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => const _CreateUserDialog(),
    );
    if (values == null || !mounted) return;

    try {
      await _functions.httpsCallable('createUserAccount').call({
        'name': values['name'],
        'email': values['email'],
        'role': values['role'],
      });

      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(
          email: values['email']!,
        );
        if (mounted) {
          _showMessage(
            'Cuenta creada. Se envió un correo para definir su contraseña.',
          );
        }
      } catch (error) {
        if (mounted) {
          _showMessage(
            'La cuenta se creó, pero no se pudo enviar el correo: '
            '${_errorMessage(error)}',
          );
        }
      }
    } catch (error) {
      if (mounted) _showMessage(_errorMessage(error));
    }
  }

  Future<void> _changeRole(String uid, String currentRole) async {
    final role = await showDialog<String>(
      context: context,
      builder: (context) => _ChangeRoleDialog(currentRole: currentRole),
    );
    if (role == null || !mounted) return;

    try {
      await _functions.httpsCallable('updateUserRole').call({
        'targetUid': uid,
        'role': role,
      });
      if (mounted) _showMessage('Rol actualizado.');
    } catch (error) {
      if (mounted) _showMessage(_errorMessage(error));
    }
  }

  Future<void> _reportAccount(String uid, String name, String email) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _ReportReasonDialog(name: name, email: email),
    );
    if (reason == null || !mounted) return;

    try {
      await _functions.httpsCallable('reportAccount').call({
        'targetUid': uid,
        'reason': reason,
      });
      if (mounted) _showMessage('Reporte guardado para revisión.');
    } catch (error) {
      if (mounted) _showMessage(_errorMessage(error));
    }
  }

  Future<void> _deleteAccount(String uid, String name, String email) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar cuenta permanentemente'),
        content: Text(
          'Se eliminarán de forma permanente la cuenta y el perfil de '
          '$name ($email), además de su foto de perfil. Esta acción no se '
          'puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Eliminar definitivamente'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _functions.httpsCallable('deleteUserAccount').call({
        'targetUid': uid,
      });
      if (mounted) _showMessage('La cuenta se eliminó permanentemente.');
    } catch (error) {
      if (mounted) _showMessage(_errorMessage(error));
    }
  }

  Future<void> _sendPasswordReset(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        _showMessage('Se envió el correo para cambiar la contraseña.');
      }
    } catch (error) {
      if (mounted) _showMessage(_errorMessage(error));
    }
  }

  Future<void> _resolveReport(
    DocumentReference<Map<String, dynamic>> report,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage(
        'La sesión de administrador expiró. Inicia sesión de nuevo.',
      );
      return;
    }

    try {
      await report.update({
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': user.uid,
        'status': 'reviewed',
      });
      if (mounted) _showMessage('Reporte marcado como revisado.');
    } catch (error) {
      if (mounted) _showMessage(_errorMessage(error));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorMessage(Object error) {
    if (error is FirebaseFunctionsException) {
      return error.message ??
          'La función de administración falló (${error.code}).';
    }
    return AuthService.messageFor(error);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _adminCheck,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AdminAccessMessage(
            message: AuthService.messageFor(snapshot.error!),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data != true) {
          return const _AdminAccessMessage(
            message: 'Tu cuenta no tiene permisos de administrador.',
          );
        }

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: AppColors.fondo,
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 12, 0),
                    child: AccountHeader(
                      signingOut: _signingOut,
                      onSignOut: _signOut,
                      onEditProfile: _editProfile,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Administración',
                        style: TextStyle(
                          color: AppColors.textoPrincipal,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const TabBar(
                    tabs: [
                      Tab(text: 'Cuentas'),
                      Tab(text: 'Reportes'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _AccountsTab(
                          onCreate: _createAccount,
                          onChangeRole: _changeRole,
                          onReport: _reportAccount,
                          onDelete: _deleteAccount,
                          onPasswordReset: _sendPasswordReset,
                        ),
                        _ReportsTab(onResolve: _resolveReport),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AccountsTab extends StatelessWidget {
  const _AccountsTab({
    required this.onCreate,
    required this.onChangeRole,
    required this.onReport,
    required this.onDelete,
    required this.onPasswordReset,
  });

  final VoidCallback onCreate;
  final Future<void> Function(String uid, String role) onChangeRole;
  final Future<void> Function(String uid, String name, String email) onReport;
  final Future<void> Function(String uid, String name, String email) onDelete;
  final Future<void> Function(String email) onPasswordReset;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Crear cuenta'),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('user')
                .orderBy('nombreCompleto')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _AdminListError(message: snapshot.error.toString());
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final accounts = snapshot.data!.docs;
              if (accounts.isEmpty) {
                return const Center(child: Text('No hay cuentas registradas.'));
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                itemCount: accounts.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final document = accounts[index];
                  final data = document.data();
                  final name =
                      data['nombreCompleto'] as String? ?? 'Sin nombre';
                  final email = data['correo'] as String? ?? '';
                  final role = data['rol'] as String? ?? 'alumno';
                  final photoUrl = data['fotoUrl'] as String?;

                  return Card(
                    color: AppColors.superficie,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primarioSuave,
                        child: photoUrl == null
                            ? const Icon(Icons.person, color: AppColors.primario)
                            : ClipOval(
                                child: Image.network(
                                  photoUrl,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.person,
                                    color: AppColors.primario,
                                  ),
                                ),
                              ),
                      ),
                      title: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '$email\n${_roleLabel(role)} · ${data['estado'] ?? 'activo'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Administrar cuenta',
                        onSelected: (action) {
                          switch (action) {
                            case 'role':
                              onChangeRole(document.id, role);
                            case 'report':
                              onReport(document.id, name, email);
                            case 'reset':
                              onPasswordReset(email);
                            case 'delete':
                              onDelete(document.id, name, email);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'role',
                            child: Text('Cambiar tipo de cuenta'),
                          ),
                          PopupMenuItem(
                            value: 'reset',
                            child: Text('Enviar cambio de contraseña'),
                          ),
                          PopupMenuItem(
                            value: 'report',
                            child: Text('Reportar cuenta'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Eliminar permanentemente'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ReportsTab extends StatelessWidget {
  const _ReportsTab({required this.onResolve});

  final Future<void> Function(DocumentReference<Map<String, dynamic>> report)
  onResolve;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('userReports')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AdminListError(message: snapshot.error.toString());
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final reports = snapshot.data!.docs;
        if (reports.isEmpty) {
          return const Center(child: Text('No hay reportes registrados.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final report = reports[index];
            final data = report.data();
            final status = data['status'] as String? ?? 'open';
            final name = data['targetName'] as String? ?? 'Cuenta';
            final email = data['targetEmail'] as String? ?? '';
            final deleted = data['accountDeleted'] == true;

            return Card(
              color: AppColors.superficie,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      email,
                      style: AppTextStyles.cuerpoSecundario,
                    ),
                    const SizedBox(height: 7),
                    Text('Motivo: ${_reasonLabel(data['reason'] as String?)}'),
                    if ((data['details'] as String? ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(data['details'] as String),
                      ),
                    if (deleted)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'La cuenta reportada fue eliminada.',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Chip(
                          label: Text(
                            status == 'reviewed' ? 'Revisado' : 'Pendiente',
                          ),
                        ),
                        const Spacer(),
                        if (status == 'open')
                          TextButton(
                            onPressed: () => onResolve(report.reference),
                            child: const Text('Marcar revisado'),
                          ),
                      ],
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
}

class _CreateUserDialog extends StatefulWidget {
  const _CreateUserDialog();

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  String _role = 'alumno';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim().toLowerCase(),
      'role': _role,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Crear cuenta'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nombre completo'),
              validator: (value) => value == null || value.trim().length < 2
                  ? 'Ingresa un nombre válido.'
                  : null,
            ),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo'),
              validator: (value) {
                final email = value?.trim().toLowerCase() ?? '';
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return 'Ingresa un correo válido.';
                }
                if (!email.endsWith('@upmh.edu.mx')) {
                  return 'Utiliza un correo @upmh.edu.mx.';
                }
                return null;
              },
            ),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Tipo de cuenta'),
              items: const [
                DropdownMenuItem(value: 'alumno', child: Text('Alumno')),
                DropdownMenuItem(value: 'tutor', child: Text('Tutor')),
                DropdownMenuItem(value: 'ambos', child: Text('Ambos')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _role = value);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Crear')),
      ],
    );
  }
}

class _ChangeRoleDialog extends StatefulWidget {
  const _ChangeRoleDialog({required this.currentRole});

  final String currentRole;

  @override
  State<_ChangeRoleDialog> createState() => _ChangeRoleDialogState();
}

class _ChangeRoleDialogState extends State<_ChangeRoleDialog> {
  late String _role = widget.currentRole;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cambiar tipo de cuenta'),
      content: DropdownButtonFormField<String>(
        initialValue: _role,
        items: const [
          DropdownMenuItem(value: 'alumno', child: Text('Alumno')),
          DropdownMenuItem(value: 'tutor', child: Text('Tutor')),
          DropdownMenuItem(value: 'ambos', child: Text('Ambos')),
        ],
        onChanged: (value) {
          if (value != null) setState(() => _role = value);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _role),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _ReportReasonDialog extends StatelessWidget {
  const _ReportReasonDialog({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      title: Text('Reportar $name'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(email, style: AppTextStyles.cuerpoSecundario),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'inactive'),
          child: const Text('Cuenta inactiva o en desuso'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'terms_violation'),
          child: const Text('Incumplimiento de reglas'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'other'),
          child: const Text('Otro motivo'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}

class _AdminAccessMessage extends StatelessWidget {
  const _AdminAccessMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class _AdminListError extends StatelessWidget {
  const _AdminListError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('No se pudo cargar la información: $message'),
      ),
    );
  }
}

String _roleLabel(String role) => switch (role) {
  'alumno' => 'Alumno',
  'tutor' => 'Tutor',
  'ambos' => 'Alumno y tutor',
  _ => role,
};

String _reasonLabel(String? reason) => switch (reason) {
  'inactive' => 'Cuenta inactiva o en desuso',
  'terms_violation' => 'Incumplimiento de reglas',
  'other' => 'Otro motivo',
  _ => 'Sin motivo',
};
