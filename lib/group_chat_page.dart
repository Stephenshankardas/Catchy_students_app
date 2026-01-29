import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'image_preview_page.dart';

class GroupChatPage extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupChatPage({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage> {
  final client = Supabase.instance.client;
  final messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  List<Map<String, dynamic>> messages = [];
  bool loading = true;
  RealtimeChannel? channel;

  @override
  void initState() {
    super.initState();
    fetchMessages();
    subscribeRealtime();
  }

  @override
  void dispose() {
    channel?.unsubscribe();
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  // 📥 FETCH MESSAGES
  Future<void> fetchMessages() async {
    final data = await client
        .from('group_messages')
        .select()
        .eq('group_id', widget.groupId)
        .order('created_at', ascending: true);

    setState(() {
      messages = List<Map<String, dynamic>>.from(data);
      loading = false;
    });

    scrollToBottom();
  }

  // 🔴 REALTIME
  void subscribeRealtime() {
    channel = client.channel('chat-${widget.groupId}');

    channel!
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'group_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'group_id',
            value: widget.groupId,
          ),
          callback: (payload) {
            final newMsg = payload.newRecord;
            if (messages.any((m) => m['id'] == newMsg['id'])) return;

            setState(() => messages.add(newMsg));
            scrollToBottom();
          },
        )
        .subscribe();
  }

  // ✉️ SEND TEXT
  Future<void> sendTextMessage() async {
    final user = client.auth.currentUser;
    final text = messageController.text.trim();
    if (user == null || text.isEmpty) return;

    await client.from('group_messages').insert({
      'group_id': widget.groupId,
      'user_id': user.id,
      'message': text,
      'file_type': 'text',
    });

    messageController.clear();
  }

  // 🖼 SEND IMAGE
  Future<void> pickAndSendImage() async {
    final picker = ImagePicker();
    final XFile? image =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image == null) return;

    final user = client.auth.currentUser;
    if (user == null) return;

    final Uint8List bytes = await image.readAsBytes();
    final fileName =
        'img_${DateTime.now().millisecondsSinceEpoch}_${image.name}';
    final path = '${widget.groupId}/$fileName';

    await client.storage.from('chat_files').uploadBinary(path, bytes);

    await client.from('group_messages').insert({
      'group_id': widget.groupId,
      'user_id': user.id,
      'file_path': path, // ✅ STORE PATH ONLY
      'file_name': image.name,
      'file_type': 'image',
    });
  }

  // 📄 SEND DOCUMENT
  Future<void> pickAndSendDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
      withData: true,
    );

    if (result == null || result.files.single.bytes == null) return;

    final user = client.auth.currentUser;
    if (user == null) return;

    final file = result.files.single;
    final path =
        '${widget.groupId}/doc_${DateTime.now().millisecondsSinceEpoch}_${file.name}';

    await client.storage.from('chat_files').uploadBinary(path, file.bytes!);

    await client.from('group_messages').insert({
      'group_id': widget.groupId,
      'user_id': user.id,
      'file_path': path, // ✅ STORE PATH ONLY
      'file_name': file.name,
      'file_type': 'document',
    });
  }

  // 🔽 SCROLL
  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // 💬 MESSAGE UI
  Widget buildMessage(Map<String, dynamic> msg, bool isMe) {
    final type = msg['file_type'];

    // 🖼 IMAGE
    if (type == 'image') {
      return FutureBuilder<String>(
        future: client.storage
            .from('chat_files')
            .createSignedUrl(msg['file_path'], 300),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(strokeWidth: 2),
            );
          }

          final imageUrl = snapshot.data!;

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ImagePreviewPage(imageUrl: imageUrl),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isMe ? const Color(0xFFEDE7FF) : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(imageUrl, width: 220),
              ),
            ),
          );
        },
      );
    }

    // 📄 DOCUMENT
    if (type == 'document') {
      return GestureDetector(
        onTap: () async {
          final url = await client.storage
              .from('chat_files')
              .createSignedUrl(msg['file_path'], 300);

          await launchUrl(
            Uri.parse(url),
            mode: LaunchMode.externalApplication,
          );
        },
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isMe ? Colors.green.shade100 : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.picture_as_pdf, color: Colors.red),
              const SizedBox(width: 8),
              SizedBox(
                width: 140,
                child: Text(
                  msg['file_name'],
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ✉️ TEXT
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF6A11CB) : Colors.grey.shade200,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(isMe ? 16 : 0),
          bottomRight: Radius.circular(isMe ? 0 : 16),
        ),
      ),
      child: Text(
        msg['message'],
        style: TextStyle(color: isMe ? Colors.white : Colors.black87),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myId = client.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
        backgroundColor: const Color(0xFF6A11CB),
        elevation: 4,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF2E9FF),
              Colors.white,
            ],
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: messages.length,
                      itemBuilder: (_, i) {
                        final msg = messages[i];
                        final isMe = msg['user_id'] == myId;

                        return Align(
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: buildMessage(msg, isMe),
                        );
                      },
                    ),
            ),

            // ✍️ INPUT BAR
            Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.image, color: Color(0xFF6A11CB)),
                    onPressed: pickAndSendImage,
                  ),
                  IconButton(
                    icon:
                        const Icon(Icons.attach_file, color: Color(0xFF6A11CB)),
                    onPressed: pickAndSendDocument,
                  ),
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      decoration: const InputDecoration(
                        hintText: 'Message...',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send, color: Color(0xFF6A11CB)),
                    onPressed: sendTextMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
