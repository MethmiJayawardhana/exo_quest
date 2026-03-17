import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('About the ExoQuest',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w400, fontSize: 20)),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/background.png'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Color.fromARGB(170, 0, 0, 0), BlendMode.darken),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16.0, 100.0, 16.0, 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('About ExoQuest'),
              const SizedBox(height: 12),
              _buildSectionBody(
                'ExoQuest is a mobile application developed to provide users with structured access to '
                'scientifically verified information about exoplanets—planets that exist beyond our solar '
                'system. The application integrates with NASA\'s Exoplanet Archive API to retrieve and '
                'present real-time astronomical data through a modern, user-friendly interface.\n\n'
                'The primary objective of ExoQuest is to support educational engagement and scientific '
                'awareness by transforming complex astronomical datasets into accessible and meaningful '
                'digital content.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('Application Purpose'),
              const SizedBox(height: 8),
              _buildSectionBody(
                'The purpose of ExoQuest is to enable users to explore a curated and continuously updated '
                'database of confirmed exoplanets. The application presents essential scientific attributes, including:\n\n'
                '• Planet name and host star\n'
                '• Discovery year\n'
                '• Planetary radius and orbital period\n'
                '• Distance from Earth\n'
                '• Classification and physical characteristics\n\n'
                'All information is dynamically retrieved from NASA\'s official data services, ensuring '
                'data accuracy, reliability, and relevance.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('System Overview'),
              const SizedBox(height: 8),
              _buildSectionBody(
                'ExoQuest is developed using Flutter as a cross-platform framework to ensure compatibility '
                'across Android and iOS devices. The system architecture follows a client-server model, '
                'where the application functions as a client that consumes data from NASA\'s public '
                'RESTful API.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('Technology Stack'),
              const SizedBox(height: 8),
              _buildSectionBody(
                '• Framework: Flutter\n'
                '• Programming Language: Dart\n'
                '• Data Source: NASA Exoplanet Archive API\n'
                '• Data Format: JSON',
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Text(title,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white));

  Widget _buildSectionBody(String text) => Text(text,
      style: const TextStyle(fontSize: 16, color: Colors.white70, height: 1.5));
}
