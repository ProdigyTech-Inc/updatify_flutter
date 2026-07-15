`UpdatifyWidget` is a Flutter widget designed to seamlessly integrate with the Updatify service. It
allows to display recent updates, announcements, or notifications from projects directly within SaaS
applications. By leveraging the Updatify API, the widget provides a user-friendly interface for
showcasing project updates, enhancing user engagement and communication.

For more info visit the Updatify [website](https://updatify.io).

### Authentication

The Updatify API requires an API token. Create one from the API tokens page in your
Updatify account and pass it to the widget via the `apiToken` parameter. Treat the token
like a password — avoid committing it to version control or hard-coding it in shipped
client code.

### Usage example

```dart
import 'package:updatify_flutter/updatify_flutter.dart';

void main() {
  const projectId = 'your_project_id'; // Replace with your actual project ID
  const apiToken = 'your_api_token';   // Replace with your actual API token
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showUpdatifyDialog(
                context,
                projectId: projectId,
                apiToken: apiToken,
              ),
              child: const Text('Recent updates'),
            )
          ),
        ),
      ),
    ),
  );
}
```
