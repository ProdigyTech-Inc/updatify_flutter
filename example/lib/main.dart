import 'package:flutter/material.dart';
import 'package:updatify_flutter/updatify_flutter.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  Future<void> _onShowDialog(BuildContext context) => showUpdatifyDialog(
        context,
        projectId: 'example_project',
        apiToken: 'your_api_token',
        itemDecoration: UpdatifyPostDecoration(),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Updatify'),
          actionsPadding: const EdgeInsets.only(right: 8),
          actions: [
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => _onShowDialog(context),
                child: const Text('Dialog'),
              ),
            ),
          ],
        ),
        body: const UpdatifyWidget(
          projectId: 'example_project',
          apiToken: 'your_api_token',
        ),
      ),
    );
  }
}
