import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'folder_page.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  final supabase = Supabase.instance.client;

  List<String> folders = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    fetchFolders();
  }

  Future<void> fetchFolders() async {
    try {
      final result = await supabase.storage.from('Documents').list();

      final folderNames =
          result.where((item) => item.id == null).map((e) => e.name).toList();

      setState(() => folders = folderNames);
    } catch (e) {
      debugPrint('Fetch folders error: $e');
    }
  }

  // ➕ CREATE FOLDER
  Future<void> createFolder() async {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Create Folder'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Folder name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;

              await supabase.storage
                  .from('Documents')
                  .uploadBinary('$name/.init', Uint8List(0));

              Navigator.pop(context);
              fetchFolders();
            },
            child: const Text('Create'),
          )
        ],
      ),
    );
  }

  // ✏️ RENAME FOLDER
  Future<void> renameFolder(String oldName) async {
    final controller = TextEditingController(text: oldName);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rename Folder'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'New folder name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty || newName == oldName) return;

              Navigator.pop(context);
              setState(() => loading = true);

              try {
                final files = await supabase.storage
                    .from('Documents')
                    .list(path: oldName);

                for (final file in files) {
                  if (file.name == '.init') continue;

                  final oldPath = '$oldName/${file.name}';
                  final newPath = '$newName/${file.name}';

                  final data = await supabase.storage
                      .from('Documents')
                      .download(oldPath);

                  await supabase.storage
                      .from('Documents')
                      .uploadBinary(newPath, data);

                  await supabase.storage.from('Documents').remove([oldPath]);
                }

                await supabase.storage
                    .from('Documents')
                    .remove(['$oldName/.init']);

                await supabase.storage
                    .from('Documents')
                    .uploadBinary('$newName/.init', Uint8List(0));

                fetchFolders();
              } catch (e) {
                debugPrint('Rename error: $e');
              }

              setState(() => loading = false);
            },
            child: const Text('Rename'),
          )
        ],
      ),
    );
  }

  // 🗑 DELETE FOLDER
  Future<void> deleteFolder(String folder) async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Folder'),
        content: const Text('Delete this folder and all files inside?'),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => loading = true);

              try {
                final files =
                    await supabase.storage.from('Documents').list(path: folder);

                final paths = files.map((f) => '$folder/${f.name}').toList();

                if (paths.isNotEmpty) {
                  await supabase.storage.from('Documents').remove(paths);
                }

                fetchFolders();
              } catch (e) {
                debugPrint('Delete error: $e');
              }

              setState(() => loading = false);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF6A11CB),
              Color(0xFF8E2DE2),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 🔙 HEADER
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Documents',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 📂 FOLDER LIST
              Expanded(
                child: loading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : folders.isEmpty
                        ? const Center(
                            child: Text(
                              'No folders created',
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: folders.length,
                            itemBuilder: (_, i) {
                              final folder = folders[i];
                              return Container(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 12,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  leading: const Icon(Icons.folder,
                                      color: Color(0xFF6A11CB)),
                                  title: Text(
                                    folder,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            FolderPage(folderName: folder),
                                      ),
                                    );
                                  },
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'rename') {
                                        renameFolder(folder);
                                      } else if (value == 'delete') {
                                        deleteFolder(folder);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'rename',
                                        child: Text('Rename'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text(
                                          'Delete',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),

      // ➕ FAB
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6A11CB),
        onPressed: createFolder,
        child: const Icon(Icons.create_new_folder),
      ),
    );
  }
}
