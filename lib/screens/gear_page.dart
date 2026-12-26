import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/gear_model.dart';
import '../providers/auth_provider.dart';
import '../providers/gear_provider.dart';
import '../widgets/top_bar.dart';

class GearPage extends StatefulWidget {
  const GearPage({super.key});

  @override
  State<GearPage> createState() => _GearPageState();
}

class _GearPageState extends State<GearPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().user?.uid;
      if (userId != null) {
        context.read<GearProvider>().listenUserGears(userId);
      }
    });
  }

  Future<void> _showGearForm({GearModel? gear}) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: gear?.name ?? '');
    final brandController = TextEditingController(text: gear?.brand ?? '');
    final modelController = TextEditingController(text: gear?.model ?? '');

    String selectedType = gear?.type ?? 'Kamera';
    bool isSaving = false;

    final gearProvider = context.read<GearProvider>();
    final userId = context.read<AuthProvider>().user?.uid;
    final messenger = ScaffoldMessenger.of(context);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(gear == null ? 'Tambah Gear' : 'Edit Gear'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: selectedType,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Gear',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Kamera',
                            child: Text('Kamera'),
                          ),
                          DropdownMenuItem(
                            value: 'Lensa',
                            child: Text('Lensa'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              selectedType = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Gear',
                          hintText: 'Contoh: Canon EOS 90D',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama gear wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: brandController,
                        decoration: const InputDecoration(
                          labelText: 'Merek',
                          hintText: 'Contoh: Canon',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Merek wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: modelController,
                        decoration: const InputDecoration(
                          labelText: 'Model (Opsional)',
                          hintText: 'Contoh: EOS 90D',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          if (userId == null) return;

                          setDialogState(() {
                            isSaving = true;
                          });

                          final newGear = GearModel(
                            id: gear?.id ?? '',
                            userId: userId,
                            name: nameController.text.trim(),
                            type: selectedType,
                            brand: brandController.text.trim(),
                            model: modelController.text.trim().isEmpty
                                ? null
                                : modelController.text.trim(),
                            createdAt: gear?.createdAt ?? DateTime.now(),
                          );

                          final success = gear == null
                              ? await gearProvider.addGear(newGear)
                              : await gearProvider.updateGear(newGear);

                          if (!dialogContext.mounted) return;

                          if (success) {
                            Navigator.pop(dialogContext);

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  gear == null
                                      ? 'Gear berhasil ditambahkan'
                                      : 'Gear berhasil diperbarui',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } else {
                            setDialogState(() {
                              isSaving = false;
                            });

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  gearProvider.errorMessage ??
                                      'Gagal menyimpan gear',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    brandController.dispose();
    modelController.dispose();
  }

  Future<void> _deleteGear(GearModel gear) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Gear'),
          content: Text('Apakah kamu yakin ingin menghapus ${gear.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final gearProvider = context.read<GearProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final success = await gearProvider.deleteGear(gear.id);

    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Gear berhasil dihapus' : 'Gagal menghapus gear',
        ),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: const TopBar(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showGearForm(),
        backgroundColor: const Color(0xFFBDF2E1),
        foregroundColor: const Color(0xFF0C2A7A),
        icon: const Icon(Icons.add),
        label: const Text(
          'Tambah Gear',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Consumer<GearProvider>(
            builder: (context, provider, child) {
              if (provider.isLoading && provider.gears.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (provider.errorMessage != null && provider.gears.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          provider.errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            final userId = context
                                .read<AuthProvider>()
                                .user
                                ?.uid;

                            if (userId != null) {
                              provider.listenUserGears(userId);
                            }
                          },
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (provider.gears.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.camera_alt_outlined,
                          size: 76,
                          color: Color(0xFF9BA4B2),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Belum Ada Gear',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0C2A7A),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tambahkan kamera atau lensa yang kamu miliki '
                          'untuk mencatat perlengkapan fotografimu.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, height: 1.5),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () => _showGearForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Gear Pertama'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0C2A7A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final cameras = provider.gears
                  .where((gear) => gear.type == 'Kamera')
                  .toList();

              final lenses = provider.gears
                  .where((gear) => gear.type == 'Lensa')
                  .toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                children: [
                  _buildSummary(provider.gears.length),
                  if (cameras.isNotEmpty) ...[
                    _buildSectionTitle('Kamera', cameras.length),
                    ...cameras.map(_buildGearCard),
                  ],
                  if (lenses.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildSectionTitle('Lensa', lenses.length),
                    ...lenses.map(_buildGearCard),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(int total) {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF0C2A7A),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.camera_enhance, color: Color(0xFFBDF2E1), size: 38),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Gear',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 5),
                Text(
                  '$total Gear Tersimpan',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0C2A7A),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFE8EDF5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0C2A7A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGearCard(GearModel gear) {
    final isCamera = gear.type == 'Kamera';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE9ECF1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFDDF8F1),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                isCamera ? Icons.camera_alt : Icons.camera,
                color: const Color(0xFF0C2A7A),
                size: 27,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    gear.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF0C2A7A),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${gear.brand}${gear.model != null ? ' • ${gear.model}' : ''}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    gear.type,
                    style: const TextStyle(
                      color: Color(0xFF0E9F77),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _showGearForm(gear: gear);
                } else if (value == 'delete') {
                  _deleteGear(gear);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 19),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 19, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Hapus', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
