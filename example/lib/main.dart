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
        itemDecoration: UpdatifyPostDecoration(),
        items: List.generate(
          10,
          (index) => UpdatifyPost(
            id: index.toString(),
            type: PostType.update,
            createdAt: DateTime(2025, 3, 17),
            author: 'Alex Sinelnikov',
            title: 'When release?',
            imageUrl:
                'https://res.cloudinary.com/doxfyhq5i/image/upload/s--Yyxlcv6N--/c_fill,f_auto,fl_progressive,w_1280/update_heros/d1040e47-d1c1-46e3-bb35-33b9ba26604f.jpg',
            body: [
              "<h3>What's happening with updatify? When release?</h3>",
              "I've been asked these questions for last 2 months on twitter. Unfortunately I do have 9-5 and thats what stops me from committing more time to updatify. At some point 9-5 turned to more like 9-9 making really low time to work on updatify.",
              'Right now I almost have landing page done, so thats pretty much last thing that stops me from making this initial release',
              'So to answer those asking when release - I think 2-3 weeks, so stay tuned!',
            ].join('\n\n'),
          ),
        ),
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
        body: UpdatifyWidget(
          projectId: 'example_project',
          items: List.generate(
            10,
            (index) => UpdatifyPost(
              id: index.toString(),
              type: PostType.update,
              createdAt: DateTime(2025, 3, 17),
              author: 'Alex Sinelnikov',
              title: 'When release?',
              imageUrl:
                  'https://res.cloudinary.com/doxfyhq5i/image/upload/s--Yyxlcv6N--/c_fill,f_auto,fl_progressive,w_1280/update_heros/d1040e47-d1c1-46e3-bb35-33b9ba26604f.jpg',
              body: [
                "<h3>What's happening with updatify? When release?</h3>",
                "I've been asked these questions for last 2 months on twitter. Unfortunately I do have 9-5 and thats what stops me from committing more time to updatify. At some point 9-5 turned to more like 9-9 making really low time to work on updatify.",
                'Right now I almost have landing page done, so thats pretty much last thing that stops me from making this initial release',
                'So to answer those asking when release - I think 2-3 weeks, so stay tuned!',
              ].join('\n\n'),
            ),
          ),
        ),
      ),
    );
  }
}
