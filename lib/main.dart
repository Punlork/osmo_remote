import 'package:flutter/material.dart';

import 'camera_link.dart';

void main() => runApp(const OsmoRemoteApp());

class OsmoRemoteApp extends StatelessWidget {
  const OsmoRemoteApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Osmo Remote',
        theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: Colors.red, useMaterial3: true),
        home: const RemoteScreen(),
      );
}

class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  final link = CameraLink();

  @override
  void dispose() {
    link.disconnect();
    link.dispose();
    super.dispose();
  }

  String _clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: link,
            builder: (context, _) {
              final s = link.status;
              final recording = s?.recording ?? false;
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(link.state, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 16),
                    if (s != null)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _Stat('Battery', '${s.battery}%', warn: s.battery <= 15),
                          _Stat('SD left', '${s.remainSeconds ~/ 60} min', warn: s.remainSeconds < 600),
                          _Stat(s.modeName, s.videoFormat),
                        ],
                      ),
                    const Spacer(),
                    if (!link.connected)
                      FilledButton(
                        onPressed: link.connect,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(72)),
                        child: const Text('Connect camera', style: TextStyle(fontSize: 22)),
                      )
                    else
                      Semantics(
                        button: true,
                        label: recording ? 'Stop recording' : 'Start recording',
                        child: GestureDetector(
                          onTap: link.toggleRecord,
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: recording ? Colors.red : Colors.grey.shade800,
                                border: Border.all(color: Colors.red, width: 8),
                              ),
                              child: Center(
                                child: Text(
                                  recording ? _clock(s!.recordSeconds) : 'REC',
                                  style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const Spacer(),
                  ],
                ),
              );
            },
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.warn = false});
  final String label, value;
  final bool warn;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: warn ? Colors.orange : null)),
          Text(label),
        ],
      );
}
