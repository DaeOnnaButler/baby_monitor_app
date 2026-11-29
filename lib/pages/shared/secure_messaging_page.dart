import 'package:flutter/material.dart';

class SecureMessagingPage extends StatefulWidget {
  const SecureMessagingPage({super.key});

  @override
  _SecureMessagingPageState createState() => _SecureMessagingPageState();
}

class _SecureMessagingPageState extends State<SecureMessagingPage> {
  final TextEditingController _messageController = TextEditingController();

  // A list of sample messages to display in the chat window
  // In a real app, this would be fetched from a database like Firebase
  final List<Map<String, dynamic>> _messages = [
    {
      'text': 'Hi Dr. Smith, I have a question about my last appointment.',
      'sender': 'patient',
      'time': '10:00 AM',
    },
    {
      'text': 'Hello, thanks for reaching out. What can I help you with?',
      'sender': 'provider',
      'time': '10:02 AM',
    },
    {
      'text': 'I wanted to ask about the results from my latest test.',
      'sender': 'patient',
      'time': '10:05 AM',
    },
    {
      'text':
          'I\'ve reviewed them and everything looks normal. Let me know if you want to discuss further.',
      'sender': 'provider',
      'time': '10:07 AM',
    },
  ];

  void _sendMessage() {
    if (_messageController.text.isNotEmpty) {
      // In a real app, you would send this message to Firestore
      print('Sending message: ${_messageController.text}');

      // For now, let's clear the text field
      _messageController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Messaging'),
        centerTitle: true,
      ),
      body: Column(
        children: <Widget>[
          // Chat messages list
          Expanded(
            child: ListView.builder(
              reverse: true, // Show the latest messages at the bottom
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final bool isPatient = message['sender'] == 'patient';
                return Align(
                  alignment:
                      isPatient ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 10.0,
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 4.0,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isPatient ? Colors.deepPurple[100] : Colors.grey[300],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      message['text'],
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          ),
          // Message input and attachment section
          Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                top: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: Row(
              children: <Widget>[
                // Attachment Button
                IconButton(
                  icon: const Icon(Icons.attach_file),
                  onPressed: () {
                    // You would add file attachment logic here
                    print('Attachment button pressed');
                  },
                ),
                // Message Input Field
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey[200],
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Send Button
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.deepPurple),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
