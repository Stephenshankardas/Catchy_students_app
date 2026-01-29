import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'image_preview_page.dart';

class FolderPage extends StatefulWidget {
  final String folderName;
  const FolderPage({super.key, required this.folderName});

  @override
  State<FolderPage> createState() => _FolderPageState();
}

class _FolderPageState extends State<FolderPage> {
  final supabase = Supabase.instance.client;

  List<FileObject> files = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    fetchFiles();
  }

  // 📂 Fetch files
  Future<void> fetchFiles() async {
    try {
      final result = await supabase.storage
          .from('Documents')
          .list(path: widget.folderName);

      setState(() {
        files = result.where((f) => f.name != '.init').toList();
      });
    } catch (e) {
      debugPrint('Fetch files error: $e');
    }
  }

  // ⬆️ Upload file
  Future<void> uploadFile() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickMedia();
    if (file == null) return;

    try {
      setState(() => loading = true);

      final Uint8List bytes = await file.readAsBytes();
      final path = '${widget.folderName}/${file.name}';

      await supabase.storage.from('Documents').uploadBinary(path, bytes);
      await fetchFiles();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ File uploaded')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Upload failed: $e')),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  // 🔍 Open file
  Future<void> openFile(String fileName) async {
    final signedUrl = await supabase.storage
        .from('Documents')
        .createSignedUrl('${widget.folderName}/$fileName', 600);

    final lower = fileName.toLowerCase();

    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ImagePreviewPage(imageUrl: signedUrl),
        ),
      );
    } else {
      final uri = Uri.parse(signedUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ Cannot open file')),
        );
      }
    }
  }

  // 🗑 Delete file
  Future<void> deleteFile(String fileName) async {
    try {
      await supabase.storage
          .from('Documents')
          .remove(['${widget.folderName}/$fileName']);

      await fetchFiles();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🗑 File deleted')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Delete failed: $e')),
      );
    }
  }

  void confirmDelete(String fileName) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete File'),
        content: Text('Delete "$fileName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await deleteFile(fileName);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // 🎯 File icon based on type
  IconData fileIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png')) {
      return Icons.image_rounded;
    }
    if (lower.endsWith('.pdf')) {
      return Icons.picture_as_pdf_rounded;
    }
    return Icons.insert_drive_file_rounded;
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
                    Expanded(
                      child: Text(
                        widget.folderName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 📄 FILE LIST
              Expanded(
                child: loading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : files.isEmpty
                        ? const Center(
                            child: Text(
                              'No files uploaded',
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: files.length,
                            itemBuilder: (_, i) {
                              final file = files[i];

                              return Container(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.12),
                                      blurRadius: 12,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  leading: Icon(
                                    fileIcon(file.name),
                                    color: const Color(0xFF6A11CB),
                                  ),
                                  title: Text(
                                    file.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  onTap: () => openFile(file.name),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_rounded,
                                        color: Colors.red),
                                    onPressed: () => confirmDelete(file.name),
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

      // ⬆️ FAB
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6A11CB),
        onPressed: uploadFile,
        child: const Icon(Icons.upload_rounded),
      ),
    );
  }
}
