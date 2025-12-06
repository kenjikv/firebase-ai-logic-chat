import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_firebase_ai/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseAuth.instance.signInAnonymously();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Chat Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: const ChatPage(),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late GenerativeModel _model;
  late ChatSession _chat; // Antes: GenerativeChat
  final List<String> _messages = [];
  final TextEditingController _controller = TextEditingController();

  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _initializeModel();
  }

  void _initializeModel() {
    // Se crea el backend apuntando a Gemini Developer API vía Firebase
    final ai = FirebaseAI.googleAI(auth: FirebaseAuth.instance);

    // Se selecciona el modelo generativo
    _model = ai.generativeModel(model: 'gemini-2.5-flash');

    // Se inicia una sesión de chat
    _chat = _model.startChat();
  }

  Future<void> _sendMessage(String userMessage) async {
    if (userMessage.trim().isEmpty) return;

    setState(() {
      _messages.add('Tú: $userMessage');
      _isSending = true;
    });

    try {
      // Enviar un solo Content, no una lista
      final response = await _chat.sendMessage(Content.text(userMessage));

      final aiText = response.text ?? '<Respuesta vacía>';

      setState(() {
        _messages.add('Asistente: $aiText');
      });
    } catch (e) {
      setState(() {
        _messages.add('Asistente: [Error al generar respuesta]');
      });
      // Diagnóstico en consola
      // ignore: avoid_print
      print('Error generando respuesta: $e');
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPressedSend() {
    final text = _controller.text;
    _controller.clear();
    _sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat con Firebase AI Logic')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message.startsWith('Tú:');

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? Colors.blue.shade100
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(message, textAlign: TextAlign.left),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) {
                      if (!_isSending) {
                        _onPressedSend();
                      }
                    },
                    decoration: const InputDecoration(
                      hintText: 'Escriba un mensaje...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isSending
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : const Icon(Icons.send),
                  onPressed: _isSending ? null : _onPressedSend,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
