import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; 
import 'dart:math' as math; // ADDED: For particle randomization
import 'firebase_options.dart'; 
import 'utils/offset_extensions.dart'; 
// --- Global Firebase Instances ---
final FirebaseFirestore _firestore = FirebaseFirestore.instance;
final FirebaseAuth _auth = FirebaseAuth.instance;
// --- 1. Main Application Entry Point ---
void main() async {
  // Required to ensure Firebase initialization is complete before running the app
  WidgetsFlutterBinding.ensureInitialized(); 
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const HealthApp());
}

class HealthApp extends StatelessWidget {
  const HealthApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gamified Wellness Challenge App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.blue).copyWith(
          secondary: Colors.pinkAccent, // Accent color for buttons/indicators
          error: Colors.red,
        ),
        canvasColor: Colors.grey[50],
        appBarTheme: const AppBarTheme(
          color: Colors.blue,
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
            textStyle: const TextStyle(fontSize: 16, color: Colors.white),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          filled: true,
          fillColor: Colors.white,
        )
      ),
      
      // Use StreamBuilder to handle Auth State changes
      home: StreamBuilder(
        stream: _auth.authStateChanges(),
        builder: (ctx, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const SplashScreen(); 
          }
          // If a user is logged in (has data), navigate to the main screen
          if (userSnapshot.hasData) {
            return const MainScreen();
          }
          // Otherwise, show the authentication screen
          return const AuthScreen();
        },
      ),
    );
  }
}


// --- 2. Main Screen with Bottom Navigation (INTEGRATES INTERACTIVE BACKGROUND) ---
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  // Initialize the FirestoreService once
  final FirestoreService _firestoreService = FirestoreService(); 

  late final List<Widget> _widgetOptions;

  @override
  void initState() {
    super.initState();
    // Pass the firestore service to screens that need it
    _widgetOptions = <Widget>[
      DashboardScreen(firestoreService: _firestoreService),
      ActivityScreen(firestoreService: _firestoreService),
      ChallengeScreen(firestoreService: _firestoreService),
      JournalScreen(firestoreService: _firestoreService),
      ProfileScreen(firestoreService: _firestoreService),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gamified Wellness'),
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            tooltip: 'Logout',
            onPressed: () {
              // Sign out the current user
              _auth.signOut();
            },
          )
        ],
      ),
      // --- NEW: Using Stack for Background Effect ---
      body: Stack(
        children: [
          // 1. Interactive Background (The moving particles/shapes following the cursor)
          // NOTE: Do NOT use IgnorePointer here, as we need the MouseRegion in the 
          // background widget to capture the cursor position.
          const InteractiveBackground(), 
          
          // 2. Main Content (The selected screen)
          _widgetOptions.elementAt(_selectedIndex),
        ],
      ),
      // --- END NEW ---
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_run),
            label: 'Activity',
          ),
          // Challenges
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Challenges',
          ),
          BottomNavigationBarItem( 
            icon: Icon(Icons.self_improvement),
            label: 'Journal',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed, // Necessary for more than 3 items
        selectedItemColor: Theme.of(context).colorScheme.secondary,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
      ),
    );
  }
}

// --- Helper Data Model for Activity Logging ---

class ActivityLogEntry {
  final String id;
  final String type; // 'Running', 'Water', 'Sleep', 'Meditation', 'Cycling'
  final String details;
  final int pointsAwarded;
  final DateTime timestamp;

  ActivityLogEntry({
    required this.id,
    required this.type,
    required this.details,
    required this.pointsAwarded,
    required this.timestamp,
  });

  factory ActivityLogEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ActivityLogEntry(
      id: doc.id,
      type: data['type'] as String? ?? 'Unknown',
      details: data['details'] as String? ?? 'No details',
      pointsAwarded: data['pointsAwarded'] as int? ?? 0,
      timestamp: (data['timestamp'] as Timestamp? ?? Timestamp.now()).toDate(),
    );
  }
}

// NEW Data Model for Journal Entry
class JournalEntry {
  final String id;
  final String mood; // e.g., 'Happy', 'Relaxed', 'Stressed'
  final String content;
  final DateTime timestamp;

  JournalEntry({
    required this.id,
    required this.mood,
    required this.content,
    required this.timestamp,
  });

  factory JournalEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return JournalEntry(
      id: doc.id,
      mood: data['mood'] as String? ?? 'Neutral',
      content: data['content'] as String? ?? 'No content',
      timestamp: (data['timestamp'] as Timestamp? ?? Timestamp.now()).toDate(),
    );
  }
}


// --- 3. Functional Screens ---

// --- 3a. Dashboard Screen ---
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.firestoreService});
  final FirestoreService firestoreService;

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser!.uid;
    
    // Using a StreamBuilder to get real-time user point updates
    return StreamBuilder<DocumentSnapshot>(
      stream: firestoreService.getUserScoreStream(userId),
      builder: (ctx, scoreSnapshot) {
        int totalPoints = 0;
        
        if (scoreSnapshot.connectionState == ConnectionState.active && scoreSnapshot.hasData && scoreSnapshot.data!.exists) {
          final data = scoreSnapshot.data!.data() as Map<String, dynamic>?;
          totalPoints = data?['totalPoints'] ?? 0;
        }

        // Mock data for the weekly activity chart (e.g., minutes of activity)
        final List<double> weeklyActivity = [30, 45, 60, 20, 50, 70, 40];
        final double maxActivity = 70; // The highest value for normalization

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // User Points and Goal Card
              _buildPointsCard(context, totalPoints),
              const SizedBox(height: 20),

              // Weekly Activity Progress Chart (Creative Dashboard)
              _buildActivityChart(context, weeklyActivity, maxActivity),
              const SizedBox(height: 20),

              // Reminder Functionality
              _buildReminderCard(context, firestoreService),
              const SizedBox(height: 20),
              
              // Motivational Message
              const Center(
                child: Text(
                  'Consistency is the key to lasting wellness!',
                  style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.blueGrey),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPointsCard(BuildContext context, int totalPoints) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Wellness Points',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue.shade700),
                ),
                const SizedBox(height: 8),
                Text(
                  '$totalPoints pts',
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.secondary),
                ),
              ],
            ),
            // Simple Progress Visualization
            SizedBox(
              width: 60,
              height: 60,
              child: CircularProgressIndicator(
                value: (totalPoints % 1000) / 1000, // Cycle progress every 1000 points
                backgroundColor: Colors.grey.shade200,
                color: Colors.green,
                strokeWidth: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityChart(BuildContext context, List<double> data, double max) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Activity (Mins)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            Container(
              height: 150,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: data.asMap().entries.map((entry) {
                  final index = entry.key;
                  final value = entry.value;
                  // Normalize height between 0.1 (min) and 1.0 (max)
                  final normalizedHeight = (value / max).clamp(0.1, 1.0); 

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(value.toInt().toString(), style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 4),
                      Container(
                        width: 15,
                        height: 150 * normalizedHeight,
                        decoration: BoxDecoration(
                          color: index == 6 ? Theme.of(context).colorScheme.secondary : Colors.blue.shade300, // Highlight current day
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 3,
                              offset: const Offset(0, 2),
                            )
                          ]
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ['M', 'T', 'W', 'T', 'F', 'S', 'S'][index],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderCard(BuildContext context, FirestoreService firestoreService) {
    // Stream to display the current reminder set by the user
    return StreamBuilder<DocumentSnapshot>(
      stream: firestoreService.getUserReminderStream(_auth.currentUser!.uid),
      builder: (ctx, snapshot) {
        String reminderTime = 'Not Set';
        String reminderMessage = 'Tap to set your daily motivation.';
        
        if (snapshot.connectionState == ConnectionState.active && snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data != null && data.containsKey('time')) {
              reminderTime = data['time'] as String;
              reminderMessage = data['message'] as String;
          }
        }
        
        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            leading: const Icon(Icons.alarm_on, color: Colors.pinkAccent, size: 30),
            title: Text('Daily Reminder: $reminderTime', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(reminderMessage),
            trailing: ElevatedButton.icon(
              icon: const Icon(Icons.edit, size: 18, color: Colors.white),
              label: const Text('SET', style: TextStyle(color: Colors.white)),
              onPressed: () => _showReminderDialog(context, firestoreService),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
            ),
          ),
        );
      }
    );
  }
  
  void _showReminderDialog(BuildContext context, FirestoreService firestoreService) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return ReminderSettingDialog(firestoreService: firestoreService);
      },
    );
  }
}

// --- Reminder Setting Dialog Widget ---
class ReminderSettingDialog extends StatefulWidget {
  const ReminderSettingDialog({super.key, required this.firestoreService});
  final FirestoreService firestoreService;

  @override
  State<ReminderSettingDialog> createState() => _ReminderSettingDialogState();
}

class _ReminderSettingDialogState extends State<ReminderSettingDialog> {
  TimeOfDay? _selectedTime;
  final TextEditingController _messageController = TextEditingController();
  
  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _presentTimePicker() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _saveReminder() async {
    if (_selectedTime == null || _messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a time and enter a message.')),
      );
      return;
    }

    final String formattedTime = _selectedTime!.format(context);
    final String message = _messageController.text.trim();
    
    // Save to Firestore
    await widget.firestoreService.setReminder(_auth.currentUser!.uid, formattedTime, message);

    if (mounted) {
      Navigator.of(context).pop(); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reminder set for $formattedTime: "$message"')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set Daily Reminder'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Time Picker
          ListTile(
            leading: const Icon(Icons.access_time, color: Colors.blue),
            title: Text(_selectedTime == null 
              ? 'Select Time' 
              : 'Time: ${_selectedTime!.format(context)}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(Icons.keyboard_arrow_down),
            onTap: _presentTimePicker,
          ),
          const SizedBox(height: 15),

          // Message Input
          TextField(
            controller: _messageController,
            decoration: const InputDecoration(
              labelText: 'Reminder Message (e.g., Hydrate now!)',
              prefixIcon: Icon(Icons.message),
            ),
            maxLength: 50,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        ElevatedButton(
          onPressed: _saveReminder,
          child: const Text('Set Reminder'),
        ),
      ],
    );
  }
}


// --- 3b. Activity Screen (Enhanced to prevent overflow and add visuals) ---
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.firestoreService});
  final FirestoreService firestoreService;

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser!.uid;

    // The Column with an Expanded ListView ensures the content scrolls correctly
    // and prevents border overflow.
    return Column(
      children: [
        // 1. Add Activity Button - Always visible at the top
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: () => _showActivityInputModal(context, firestoreService),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Log New Activity', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(50), // Full width button
              backgroundColor: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ),

        // 2. Activity Summary Card (Visual Representation)
        _buildActivitySummaryCard(context, userId, firestoreService),

        // 3. Activity History (Fills the rest of the page)
        Expanded(
          child: _buildActivityHistory(context, userId, firestoreService),
        ),
      ],
    );
  }

  void _showActivityInputModal(BuildContext context, FirestoreService firestoreService) {
    showDialog(
      context: context,
      builder: (ctx) => ActivityInputModal(firestoreService: firestoreService),
    );
  }

  // Visual Widget: Summary Card (Visual Representation)
  Widget _buildActivitySummaryCard(BuildContext context, String userId, FirestoreService firestoreService) {
    // Stream to calculate daily summary (e.g., total points earned today)
    // NOTE: This uses the stream from all activities but filters for "today" in the builder.
    return StreamBuilder<QuerySnapshot>(
      stream: firestoreService.getActivitiesStream(userId),
      builder: (ctx, snapshot) {
        int totalToday = 0;
        String mostFrequentType = 'None';
        Map<String, int> typeCounts = {};

        if (snapshot.hasData) {
          final now = DateTime.now();
          for (var doc in snapshot.data!.docs) {
            final entry = ActivityLogEntry.fromFirestore(doc);
            if (entry.timestamp.day == now.day && entry.timestamp.month == now.month && entry.timestamp.year == now.year) {
              totalToday += entry.pointsAwarded;
              typeCounts[entry.type] = (typeCounts[entry.type] ?? 0) + 1;
            }
          }
          if (typeCounts.isNotEmpty) {
            mostFrequentType = typeCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
          }
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text('Today\'s Points', style: TextStyle(color: Colors.grey.shade600)),
                    Text('$totalToday', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.green.shade600,
                      fontWeight: FontWeight.bold,
                    )),
                  ],
                ),
                // Using SizedBox as a visual divider instead of VerticalDivider which requires specific parents
                SizedBox(
                  height: 40,
                  child: VerticalDivider(width: 20, color: Colors.grey.shade300),
                ),
                Column(
                  children: [
                    Text('Top Activity', style: TextStyle(color: Colors.grey.shade600)),
                    Row(
                      children: [
                        Icon(_getActivityIcon(mostFrequentType), color: _getActivityColor(mostFrequentType), size: 24),
                        const SizedBox(width: 5),
                        Text(mostFrequentType, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Visual Widget: Activity History List
  Widget _buildActivityHistory(BuildContext context, String userId, FirestoreService firestoreService) {
    return StreamBuilder<QuerySnapshot>(
      stream: firestoreService.getActivitiesStream(userId),
      builder: (ctx, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No activities logged yet. Tap "Log New Activity" to start!'));
        }

        final activities = snapshot.data!.docs.map((doc) => ActivityLogEntry.fromFirestore(doc)).toList();

        // ListView.builder ensures only visible items are built, preventing performance issues/overflow.
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          itemCount: activities.length,
          itemBuilder: (ctx, index) {
            final activity = activities[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: _getActivityColor(activity.type),
                  child: Icon(_getActivityIcon(activity.type), color: Colors.white),
                ),
                title: Text(activity.type, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${activity.details} - ${DateFormat('h:mm a, d MMM').format(activity.timestamp)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('+${activity.pointsAwarded} pts', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
  
  // Helper functions for activity visuals
  Color _getActivityColor(String type) {
    switch (type) {
      case 'Running':
      case 'Cycling':
        return Colors.blue;
      case 'Water':
        return Colors.cyan;
      case 'Sleep':
        return Colors.indigo;
      case 'Meditation':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(String type) {
    switch (type) {
      case 'Running':
        return Icons.directions_run;
      case 'Cycling':
        return Icons.directions_bike;
      case 'Water':
        return Icons.local_drink;
      case 'Sleep':
        return Icons.bedtime;
      case 'Meditation':
        return Icons.self_improvement;
      default:
        return Icons.fitness_center;
    }
  }
}

// --- Activity Input Modal Widget ---
class ActivityInputModal extends StatefulWidget {
  const ActivityInputModal({super.key, required this.firestoreService});
  final FirestoreService firestoreService;

  @override
  State<ActivityInputModal> createState() => _ActivityInputModalState();
}

class _ActivityInputModalState extends State<ActivityInputModal> {
  final _formKey = GlobalKey<FormState>();
  String _selectedType = 'Running';
  String _details = '';
  int _duration = 30; // Default minutes or units
  
  final List<String> _activityTypes = ['Running', 'Water', 'Sleep', 'Meditation', 'Cycling'];

  // Calculates points based on activity type and duration/units
  int _calculatePoints() {
    switch (_selectedType) {
      case 'Running':
      case 'Cycling':
        return _duration * 2; // 2 points per minute
      case 'Sleep':
        // Assuming duration is in minutes for sleep. 10 points/hour = 10 points/60 mins = 0.166 pts/min
        // Using a flat rate for simplicity: 1 point per 30 minutes.
        return (_duration / 30 * 1).round(); 
      case 'Water':
        return _duration * 5; // 5 points per unit (e.g., glass)
      case 'Meditation':
        return _duration * 3; // 3 points per minute
      default:
        return 0;
    }
  }
  
  void _submit() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final points = _calculatePoints();
      
      String durationLabel = _selectedType == 'Water' ? 'units of water' : 'minutes of $_selectedType';
      String finalDetails = 'Logged $_duration $durationLabel. ${_details.isEmpty ? '' : 'Notes: $_details'}';
      
      await widget.firestoreService.logActivity(
        _auth.currentUser!.uid, 
        _selectedType, 
        finalDetails, 
        points,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Activity logged! Awarded $points points.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Log New Activity'),
      content: Form(
        key: _formKey,
        // SingleChildScrollView prevents overflow in the dialog
        child: SingleChildScrollView( 
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Activity Type'),
                value: _selectedType,
                items: _activityTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                    // Set sensible defaults based on activity type
                    // Sleep default: 480 minutes (8 hours)
                    _duration = _selectedType == 'Water' ? 1 : (_selectedType == 'Sleep' ? 480 : 30);
                  });
                },
              ),
              const SizedBox(height: 15),
              
              // Duration/Units Input
              TextFormField(
                initialValue: _duration.toString(),
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _selectedType == 'Water' ? 'Units (e.g., glasses)' : (_selectedType == 'Sleep' ? 'Duration (minutes, e.g., 480 for 8hrs)' : 'Duration (minutes)'),
                  prefixIcon: const Icon(Icons.timer),
                ),
                validator: (value) {
                  if (value == null || int.tryParse(value) == null || int.parse(value) <= 0) {
                    return 'Please enter a valid positive number.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _duration = int.parse(value!);
                },
              ),
              const SizedBox(height: 15),
              
              // Details Input
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  prefixIcon: Icon(Icons.notes),
                ),
                maxLines: 2,
                onSaved: (value) {
                  _details = value!.trim();
                },
              ),
              const SizedBox(height: 20),
              
              // Estimated Points Preview
              Text(
                'Est. Points: ${_calculatePoints()} pts',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green.shade600),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Log Activity'),
        ),
      ],
    );
  }
}


// --- 3c. Profile Screen with Editable Fields ---
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.firestoreService});
  final FirestoreService firestoreService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  String _userName = '';
  String _userGoal = '';
  bool _isLoading = false;

  // Initial load to fetch current profile data
  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  void _loadUserProfile() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final userId = _auth.currentUser!.uid;
      final profile = await widget.firestoreService.getUserProfile(userId);
      if (mounted && profile.exists) {
        final data = profile.data() as Map<String, dynamic>?;
        setState(() {
          _userName = data?['name'] ?? 'Set your Name';
          _userGoal = data?['goal'] ?? 'Set your wellness goal';
        });
      }
    } catch (e) {
      print('Error loading profile: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() {
        _isLoading = true;
      });

      try {
        await widget.firestoreService.updateUserProfile(
          _auth.currentUser!.uid, 
          _userName, 
          _userGoal,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save profile: $e')),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final userEmail = user?.email ?? 'N/A';
    final userId = user?.uid ?? 'N/A';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Center(
                  child: CircleAvatar(
                    radius: 40,
                    child: Icon(Icons.person, size: 50),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    userEmail, 
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Center(
                  child: SelectableText(
                    'ID: $userId', 
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
                const Divider(height: 30),

                // Name Input
                TextFormField(
                  initialValue: _userName == 'Set your Name' ? '' : _userName,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.badge),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().length < 2) {
                      return 'Please enter a valid name.';
                    }
                    return null;
                  },
                  onSaved: (value) {
                    _userName = value!.trim();
                  },
                ),
                const SizedBox(height: 15),

                // Wellness Goal Input
                TextFormField(
                  initialValue: _userGoal == 'Set your wellness goal' ? '' : _userGoal,
                  decoration: const InputDecoration(
                    labelText: 'Wellness Goal',
                    prefixIcon: Icon(Icons.track_changes),
                  ),
                  maxLines: 2,
                  validator: (value) {
                    if (value == null || value.trim().length < 5) {
                      return 'Please enter a specific goal.';
                    }
                    return null;
                  },
                  onSaved: (value) {
                    _userGoal = value!.trim();
                  },
                ),
                const SizedBox(height: 30),

                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton.icon(
                        onPressed: _saveProfile,
                        icon: const Icon(Icons.save, color: Colors.white),
                        label: const Text('Save Profile'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- 3d. Journal/Goal Tracking Screen ---
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, required this.firestoreService});
  final FirestoreService firestoreService;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  String _selectedMood = 'Happy';
  final TextEditingController _journalController = TextEditingController();
  final List<String> _moods = ['Happy', 'Relaxed', 'Focused', 'Stressed', 'Tired'];

  void _logJournalEntry() async {
    if (_journalController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write something before logging.')),
      );
      return;
    }

    await widget.firestoreService.logJournalEntry(
      _auth.currentUser!.uid,
      _selectedMood,
      _journalController.text.trim(),
    );

    _journalController.clear();
    setState(() {
      _selectedMood = 'Happy'; // Reset mood
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Journal entry logged! Awarded 5 points for reflection.')),
      );
    }
  }

  @override
  void dispose() {
    _journalController.dispose();
    super.dispose();
  }

  // Helper to get an icon based on mood string
  IconData _getMoodIcon(String mood) {
    switch (mood) {
      case 'Happy': return Icons.sentiment_very_satisfied;
      case 'Relaxed': return Icons.sentiment_satisfied;
      case 'Focused': return Icons.lightbulb_outline;
      case 'Stressed': return Icons.sentiment_dissatisfied;
      case 'Tired': return Icons.hotel;
      default: return Icons.sentiment_neutral;
    }
  }
  
  // Helper to get color based on mood string
  Color _getMoodColor(String mood) {
    switch (mood) {
      case 'Happy': return Colors.amber;
      case 'Relaxed': return Colors.green;
      case 'Focused': return Colors.blue;
      case 'Stressed': return Colors.red.shade400;
      case 'Tired': return Colors.indigo.shade400;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser!.uid;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Goal Tracking Card (Fetches user goal from profile)
          _buildGoalTrackingCard(context, userId),
          const SizedBox(height: 20),

          // 2. Daily Mood Logger Input
          _buildMoodLogger(context),
          const SizedBox(height: 20),

          // 3. Journal History
          Text(
            'Recent Journal Entries',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          // Added constraints for the ListView to prevent overflow inside SingleChildScrollView
          _buildJournalHistory(context, userId),
        ],
      ),
    );
  }

  Widget _buildGoalTrackingCard(BuildContext context, String userId) {
    return StreamBuilder<DocumentSnapshot>(
      // NEW Stream to listen for real-time goal changes from the profile
      stream: widget.firestoreService.getUserProfileStream(userId), 
      builder: (context, snapshot) {
        String goal = 'Loading Goal...';
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          goal = data?['goal'] ?? 'Set your wellness goal in Profile!';
        }
        
        return Card(
          elevation: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          color: Colors.blue.shade50,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Core Wellness Goal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent),
                ),
                const Divider(),
                Text(
                  goal,
                  style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.black87),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: 0.7, // Mock progress (70%) - Could be calculated from points
                  backgroundColor: Colors.grey.shade300,
                  color: Theme.of(context).colorScheme.secondary,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                ),
                const SizedBox(height: 5),
                const Text('70% Progress to next milestone', style: TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMoodLogger(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How are you feeling today?',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            
            // Mood Selection Row (Beautiful Icon Buttons)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: _moods.map((mood) {
                final isSelected = _selectedMood == mood;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedMood = mood;
                    });
                  },
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: isSelected ? _getMoodColor(mood).withOpacity(0.2) : Colors.transparent,
                        child: Icon(
                          _getMoodIcon(mood),
                          size: 30,
                          color: isSelected ? _getMoodColor(mood) : Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mood,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? _getMoodColor(mood) : Colors.grey.shade600,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 20),
            
            // Journal Text Input
            TextField(
              controller: _journalController,
              decoration: InputDecoration(
                labelText: 'Quick thoughts or reflection...',
                hintText: 'What contributed to your mood today?',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                prefixIcon: Icon(Icons.edit_note, color: _getMoodColor(_selectedMood)),
              ),
              maxLines: 3,
            ),
            
            const SizedBox(height: 15),
            
            Center(
              child: ElevatedButton.icon(
                onPressed: _logJournalEntry,
                icon: const Icon(Icons.check_circle, color: Colors.white),
                label: const Text('Log Mood & Reflection', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _getMoodColor(_selectedMood),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJournalHistory(BuildContext context, String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: widget.firestoreService.getJournalStream(userId),
      builder: (ctx, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No journal entries yet. Log your first reflection!'));
        }

        final entries = snapshot.data!.docs.map((doc) => JournalEntry.fromFirestore(doc)).toList();

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(), // Important to prevent overflow inside SingleChildScrollView
          itemCount: entries.length,
          itemBuilder: (ctx, index) {
            final entry = entries[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                leading: Icon(_getMoodIcon(entry.mood), color: _getMoodColor(entry.mood), size: 30),
                title: Text('${entry.mood} Mood Log', style: TextStyle(fontWeight: FontWeight.bold, color: _getMoodColor(entry.mood))),
                subtitle: Text(
                  '${entry.content} - ${DateFormat('d MMM, h:mm a').format(entry.timestamp)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          },
        );
      },
    );
  }
}


// --- 4. Splash Screen for Loading ---
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).primaryColor,
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 20),
            Text('Starting Health App...', style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
      ),
    );
  }
}

// --- 5. Firestore Service (NEW CLASS) ---
class FirestoreService {
  // Saves the initial user profile (called on sign up)
  Future<void> saveNewUserProfile(String userId, String email) async {
    // 1. Create the user profile document
    await _firestore.collection('users').doc(userId).set({
      'email': email,
      'name': 'New User',
      'goal': 'Set your wellness goal',
      'createdAt': Timestamp.now(),
    });

    // 2. Create the initial challenge score document for the leaderboard
    await _firestore.collection('challenge_scores').doc(userId).set({
      'email': email,
      'totalPoints': 0,
      'lastUpdate': Timestamp.now(),
    });
    
    // 3. Create a reminders document (optional, but good for clean structure)
    await _firestore.collection('users').doc(userId).collection('settings').doc('reminder').set({
      'time': 'Not Set',
      'message': 'No reminder set.',
    });
  }

  // Updates user profile (called from ProfileScreen)
  Future<void> updateUserProfile(String userId, String name, String goal) async {
    await _firestore.collection('users').doc(userId).update({
      'name': name,
      'goal': goal,
    });
  }

  // Gets user profile document (used for initial state in ProfileScreen)
  Future<DocumentSnapshot> getUserProfile(String userId) {
    return _firestore.collection('users').doc(userId).get();
  }

  // NEW: Gets user profile stream (used for goal tracking in JournalScreen)
  Stream<DocumentSnapshot> getUserProfileStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots();
  }

  // Gets user total points (used in DashboardScreen for real-time update)
  Stream<DocumentSnapshot> getUserScoreStream(String userId) {
    return _firestore.collection('challenge_scores').doc(userId).snapshots();
  }

  // Awards points (used in ChallengeScreen upon completion)
  Future<void> awardPoints(String userId, int points) async {
    final scoreRef = _firestore.collection('challenge_scores').doc(userId);
    
    await scoreRef.set({
      'totalPoints': FieldValue.increment(points),
      'lastUpdate': Timestamp.now(),
    }, SetOptions(merge: true)); // Use merge to update without overwriting other fields
  }
  
  // Sets the reminder message and time
  Future<void> setReminder(String userId, String time, String message) async {
      await _firestore.collection('users').doc(userId).collection('settings').doc('reminder').set({
      'time': time,
      'message': message,
      'setAt': Timestamp.now(),
    });
  }
  
  // Gets the current reminder setting
  Stream<DocumentSnapshot> getUserReminderStream(String userId) {
      return _firestore.collection('users').doc(userId).collection('settings').doc('reminder').snapshots();
  }

  // Gets leaderboard data
  Stream<QuerySnapshot> getLeaderboardStream() {
    return _firestore
        .collection('challenge_scores')
        .orderBy('totalPoints', descending: true)
        .limit(10) // Only show top 10
        .snapshots();
  }
  
  // --- Activity Logging Methods ---
  
  // Logs a new activity and awards points
  Future<void> logActivity(String userId, String type, String details, int points) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('activities')
        .add({
      'type': type,
      'details': details,
      'pointsAwarded': points,
      'timestamp': Timestamp.now(),
    });
    // Also award points to the total score
    await awardPoints(userId, points);
  }

  // Gets the stream of logged activities
  Stream<QuerySnapshot> getActivitiesStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('activities')
        .orderBy('timestamp', descending: true)
        .limit(20) // Limit to last 20 activities
        .snapshots();
  }

  // NEW: Logs a new journal entry
  Future<void> logJournalEntry(String userId, String mood, String content) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('journal')
        .add({
      'mood': mood,
      'content': content,
      'timestamp': Timestamp.now(),
    });
    // Award a small amount of points for self-reflection
    await awardPoints(userId, 5); 
  }

  // NEW: Gets the stream of logged journal entries
  Stream<QuerySnapshot> getJournalStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('journal')
        .orderBy('timestamp', descending: true)
        .limit(10) // Limit to last 10 entries
        .snapshots();
  }
}

// --- 6. Authentication Screen (Login/Signup) ---
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  var _isLogin = true;
  var _userEmail = '';
  var _userPassword = '';
  var _isLoading = false;

  void _submitAuthForm() async {
    final isValid = _formKey.currentState!.validate();
    FocusScope.of(context).unfocus(); 

    if (isValid) {
      _formKey.currentState!.save();
      
      setState(() {
        _isLoading = true;
      });

      try {
        UserCredential userCredential;

        if (_isLogin) {
          // Log in user
          userCredential = await _auth.signInWithEmailAndPassword(
            email: _userEmail,
            password: _userPassword,
          );
        } else {
          // Sign up new user
          userCredential = await _auth.createUserWithEmailAndPassword(
            email: _userEmail,
            password: _userPassword,
          );
          
          // IMPORTANT: Initialize profile data on sign-up
          await _firestoreService.saveNewUserProfile(userCredential.user!.uid, _userEmail);
        }
      } on FirebaseAuthException catch (e) {
        String message = 'An error occurred, please check your credentials!';

        if (e.message != null) {
          message = e.message!;
        }

        // Show error message to the user
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      } catch (err) {
        print(err);
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).primaryColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            margin: const EdgeInsets.all(20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15.0),
            ),
            elevation: 10,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // App Logo/Icon
                    Container(
                      margin: const EdgeInsets.only(
                        top: 10,
                        bottom: 20,
                      ),
                      width: 150,
                      height: 150,
                      child: Icon(
                        _isLogin ? Icons.lock_open : Icons.person_add,
                        size: 80,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    
                    // Email Input
                    TextFormField(
                      key: const ValueKey('email'),
                      autocorrect: false,
                      textCapitalization: TextCapitalization.none,
                      enableSuggestions: false,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email),
                      ),
                      validator: (value) {
                        if (value == null || !value.contains('@')) {
                          return 'Please enter a valid email address.';
                        }
                        return null;
                      },
                      onSaved: (value) {
                        _userEmail = value!.trim();
                      },
                    ),
                    
                    const SizedBox(height: 12),

                    // Password Input
                    TextFormField(
                      key: const ValueKey('password'),
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 6) {
                          return 'Password must be at least 6 characters long.';
                        }
                        return null;
                      },
                      onSaved: (value) {
                        _userPassword = value!.trim();
                      },
                    ),

                    const SizedBox(height: 20),

                    // Submit Button
                    if (_isLoading) 
                      const CircularProgressIndicator() 
                    else 
                      ElevatedButton(
                        onPressed: _submitAuthForm,
                        child: Text(_isLogin ? 'LOGIN' : 'SIGN UP'),
                      ),

                    const SizedBox(height: 10),

                    // Toggle Button
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isLogin = !_isLogin;
                        });
                      },
                      child: Text(
                        _isLogin 
                          ? 'Need an account? Sign Up' 
                          : 'Already have an account? Login', 
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- 7. Challenge Screen (Completed) ---

class Challenge {
  final String id; // Added ID for Firestore tracking
  final String title;
  final String description;
  final IconData icon; 
  final int points;

  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.points,
  });
}

class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({super.key, required this.firestoreService});
  final FirestoreService firestoreService;

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  // Mock Challenges
  final List<Challenge> _challenges = const [
    Challenge(
      id: 'water_goal',
      title: 'Hydration Hero',
      description: 'Drink 8 units of water today (Log in Activity tab).',
      icon: Icons.local_drink,
      points: 50,
    ),
    Challenge(
      id: 'step_goal',
      title: 'Active Commuter',
      description: 'Log 60+ minutes of running or cycling.',
      icon: Icons.directions_walk,
      points: 100,
    ),
    Challenge(
      id: 'sleep_goal',
      title: 'Deep Sleeper',
      description: 'Log 7+ hours of quality sleep.',
      icon: Icons.bedtime,
      points: 75,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser!.uid;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLeaderboard(),
          const SizedBox(height: 20),
          Text(
            'Daily Wellness Challenges',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          // Using a map and spread operator to render the list of cards
          ..._challenges.map((challenge) => _buildChallengeCard(context, challenge, userId)).toList(),
        ],
      ),
    );
  }

  // Helper widget to build the challenge card
  Widget _buildChallengeCard(BuildContext context, Challenge challenge, String userId) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(challenge.icon, color: Theme.of(context).colorScheme.secondary, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    challenge.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '+${challenge.points} pts',
                  style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(challenge.description),
            const SizedBox(height: 10),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  // Simulate completing the challenge and awarding points
                  widget.firestoreService.awardPoints(userId, challenge.points);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${challenge.title} completed! ${challenge.points} points awarded. Check the Dashboard!')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                ),
                child: const Text('Claim Reward', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper widget to build the leaderboard
  Widget _buildLeaderboard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.leaderboard, color: Colors.blue, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Top 10 Leaderboard',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const Divider(),
            // Leaderboard Stream Builder
            StreamBuilder<QuerySnapshot>(
              stream: widget.firestoreService.getLeaderboardStream(),
              builder: (ctx, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No scores yet. Start a challenge!'));
                }

                final scores = snapshot.data!.docs;

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: scores.length,
                  itemBuilder: (ctx, index) {
                    final scoreData = scores[index].data() as Map<String, dynamic>;
                    final points = scoreData['totalPoints'] ?? 0;
                    final email = scoreData['email'] as String? ?? 'Anonymous';
                    final displayName = email.split('@')[0];
                    final isCurrentUser = scores[index].id == _auth.currentUser!.uid;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isCurrentUser ? Colors.pinkAccent : Colors.blueGrey.shade100,
                        child: Text('${index + 1}', style: TextStyle(color: isCurrentUser ? Colors.white : Colors.black)),
                      ),
                      title: Text(
                        displayName,
                        style: TextStyle(fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.normal),
                      ),
                      trailing: Text(
                        '$points pts',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isCurrentUser ? Colors.pinkAccent : Colors.blue.shade700,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// --- Interactive Zen Flow Background (UPDATED) ---

// Data model for a single moving particle
class Particle {
  Offset position;
  double radius;
  Color color;
  double speed;
  Offset currentVelocity; 

  Particle({
    required this.position,
    required this.radius,
    required this.color,
    required this.speed,
    required this.currentVelocity,
  });

  // Updates position, incorporating target force and wrapping
  void move(Size size, Offset target) {
    // 1. Calculate force vector towards the target (mouse)
    Offset toTarget = target - position;
    
    // Calculate the normalized vector (direction) towards the target
    // If distance is large, normalize it for smooth, consistent speed.
    // If distance is small, slow down the attraction force.
    Offset attractionVector = toTarget.distance > 1.0 
      ? toTarget.normalize() 
      : toTarget * 0.01; 
      
    // Combine current momentum and attraction for smooth movement
    // Use 90% current momentum (inertia) and 10% attraction force
    // Normalizing the result maintains a constant overall speed (speed property).
    Offset newVelocity = (currentVelocity * 0.9 + attractionVector * 0.1).normalize();
    
    currentVelocity = newVelocity; // Update velocity state
    position = position + currentVelocity * speed;

    // Wrap around logic (Kept for persistent movement)
    if (position.dx < -radius) position = Offset(size.width + radius, position.dy);
    if (position.dx > size.width + radius) position = Offset(-radius, position.dy);
    if (position.dy < -radius) position = Offset(position.dx, size.height + radius);
    if (position.dy > size.height + radius) position = Offset(position.dx, -radius);
  }
}

class InteractiveBackground extends StatefulWidget {
  const InteractiveBackground({super.key});

  @override
  State<InteractiveBackground> createState() => _InteractiveBackgroundState();
}

class _InteractiveBackgroundState extends State<InteractiveBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Particle> _particles = [];
  Offset _mousePosition = Offset.zero; // Tracks the cursor position

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 15), 
      vsync: this,
    )..repeat(); 

    _controller.addListener(() {
      setState(() {
        // Force a rebuild on every animation tick to update particle positions
      });
    });

    _initializeParticles();
  }
  
  void _initializeParticles() {
    final colors = [
      Colors.blue.withOpacity(0.3),
      Colors.pinkAccent.withOpacity(0.3),
      Colors.cyan.withOpacity(0.25),
      Colors.purple.withOpacity(0.2),
    ];
    
    // Increase the number of particles and make them smaller
    for (int i = 0; i < 50; i++) {
      // Give each particle a small, random initial velocity
      final initialVelocity = Offset(
          (math.Random().nextDouble() - 0.5) * 2, // -1.0 to 1.0
          (math.Random().nextDouble() - 0.5) * 2, // -1.0 to 1.0
        ).normalize();
      
      _particles.add(Particle(
        position: Offset(
          math.Random().nextDouble() * 400, 
          math.Random().nextDouble() * 600, 
        ),
        radius: 10.0 + (math.Random().nextDouble() * 10.0), // radius between 10 and 20
        color: colors[i % colors.length],
        speed: 0.5 + (math.Random().nextDouble() * 1.5), // speed between 0.5 and 2.0
        currentVelocity: initialVelocity,
      ));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  // Mouse movement handler
  void _updateMousePosition(PointerEvent details) {
    // Only update if the position actually changed to avoid unnecessary rebuilds
    // The details.localPosition is relative to the MouseRegion.
    if (_mousePosition != details.localPosition) {
      setState(() {
        _mousePosition = details.localPosition;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // MouseRegion must wrap the CustomPaint to capture events
    return MouseRegion(
      // 1. Capture mouse movement events
      onHover: _updateMousePosition,
      onEnter: _updateMousePosition,
      // 2. Wrap the CustomPaint
      child: CustomPaint(
        painter: ParticlePainter(
          animation: _controller,
          particles: _particles,
          mousePosition: _mousePosition, // Pass the mouse position to the painter
        ),
        child: Container(
          width: double.infinity, 
          height: double.infinity,
          // Optional: Add a very slight base gradient to the background for depth
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).canvasColor, 
                Colors.blue.shade50.withOpacity(0.5)
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// CustomPainter to draw the particles efficiently
class ParticlePainter extends CustomPainter {
  final Animation<double> animation;
  final List<Particle> particles;
  final Offset mousePosition; // New property for cursor target

  ParticlePainter({
    required this.animation, 
    required this.particles,
    required this.mousePosition,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    // On every paint call, move all the particles
    for (var particle in particles) {
      // Pass the current mouse position as the target for movement
      particle.move(size, mousePosition); 

      final paint = Paint()
        ..color = particle.color
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0); // Soft glow

      // Draw the particle
      canvas.drawCircle(particle.position, particle.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ParticlePainter oldDelegate) {
    // Repaint on every tick AND if the mouse position changes
    // Since the painter is constructed with repaint: animation, returning true is enough
    return true; 
  }
}
