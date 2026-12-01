
import 'package:flutter/material.dart';
import '../../services/python_ai_service.dart';

const Color chatPrimary = Color(0xFF102C35);
const Color chatAccent = Color(0xFF18A999);
const Color chatBackground = Color(0xFFF7F7F2);
const Color chatMuted = Color(0xFF778387);

class AIConversationScreen extends StatefulWidget {
  const AIConversationScreen({super.key});

  @override
  State<AIConversationScreen> createState() =>
      _AIConversationScreenState();
}

class _AIConversationScreenState extends State<AIConversationScreen> {
  final TextEditingController messageController =
  TextEditingController();

  final ScrollController scrollController =
  ScrollController();

  bool isLoading = false;

  final List<Map<String, dynamic>> messages = [
    {
      'text':
      'Hi! I am Safarivo AI. I can help you plan your next journey.\n\n'
          'Tell me where you want to go, your budget, how many people are travelling, '
          'and what kind of experience you are looking for.',
      'isUser': false,
    },
  ];

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if (text.isEmpty || isLoading) return;

    setState(() {
      messages.add({
        'text': text,
        'isUser': true,
      });
      isLoading = true;
    });

    messageController.clear();
    scrollToBottom();

    try {
      print('Sending message to backend: $text');

      final reply = await PythonAIService.sendMessage(text);

      print('AI Reply: $reply');

      if (!mounted) return;

      setState(() {
        messages.add({
          'text': reply,
          'isUser': false,
        });
      });
    } catch (e) {
      print('API ERROR: $e');

      if (!mounted) return;

      setState(() {
        messages.add({
          'text': 'Connection error:\n$e',
          'isUser': false,
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        scrollToBottom();
      }
    }
  }

  Widget buildMessage(Map<String, dynamic> message) {
    final bool isUser = message['isUser'];

    return Align(
      alignment: isUser
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: isUser ? chatPrimary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 18),
          ),
          border: isUser
              ? null
              : Border.all(
            color: const Color(0xFFE7ECEB),
          ),
        ),
        child: Text(
          message['text'],
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: isUser ? Colors.white : chatPrimary,
          ),
        ),
      ),
    );
  }

  Widget buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFE7ECEB),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: chatAccent,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Safarivo AI is thinking...',
              style: TextStyle(
                color: chatMuted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: chatBackground,
      appBar: AppBar(
        backgroundColor: chatBackground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: chatPrimary,
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: chatPrimary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: chatAccent,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Safarivo AI',
                  style: TextStyle(
                    color: chatPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Travel Planning Assistant',
                  style: TextStyle(
                    color: chatMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(
                20,
                20,
                20,
                20,
              ),
              itemCount: messages.length + (isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (isLoading && index == messages.length) {
                  return buildTypingIndicator();
                }

                return buildMessage(messages[index]);
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              20,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                  color: Color(0xFFE8ECEB),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: chatBackground,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFE5E9E8),
                        ),
                      ),
                      child: TextField(
                        controller: messageController,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization:
                        TextCapitalization.sentences,
                        onSubmitted: (_) => sendMessage(),
                        decoration: const InputDecoration(
                          hintText: 'Tell me about your trip...',
                          hintStyle: TextStyle(
                            color: chatMuted,
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  GestureDetector(
                    onTap: isLoading ? null : sendMessage,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: isLoading
                            ? chatMuted
                            : chatAccent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        isLoading
                            ? Icons.hourglass_top
                            : Icons.arrow_upward,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
