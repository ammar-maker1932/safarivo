
import 'package:flutter/material.dart';
import 'ai_trip_result_screen.dart';

const Color plannerPrimary = Color(0xFF102C35);
const Color plannerAccent = Color(0xFF18A999);
const Color plannerBackground = Color(0xFFF7F7F2);
const Color plannerMuted = Color(0xFF778387);

class AITripPlannerScreen extends StatefulWidget {
  const AITripPlannerScreen({super.key});

  @override
  State<AITripPlannerScreen> createState() =>
      _AITripPlannerScreenState();
}

class _AITripPlannerScreenState extends State<AITripPlannerScreen> {
  final TextEditingController budgetController =
  TextEditingController();

  String? selectedDestination;
  int duration = 3;
  int travellers = 2;
  String travelStyle = 'Balanced';

  final List<String> destinations = [
    'Hunza',
    'Skardu',
    'Naran',
    'Fairy Meadows',
    'Swat',
    'Murree',
  ];

  final List<String> interests = [
    'Nature',
    'Adventure',
    'Mountains',
    'Lakes',
    'Photography',
    'Camping',
    'Relaxation',
    'Hiking',
  ];

  final Set<String> selectedInterests = {};

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  void generateTrip() {
    if (selectedDestination == null ||
        budgetController.text.trim().isEmpty ||
        selectedInterests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select destination, budget and interests.',
          ),
        ),
      );
      return;
    }

    final parsedBudget = double.tryParse(budgetController.text.trim());

    if (parsedBudget == null || parsedBudget <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid budget.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AITripResultScreen(
          destination: selectedDestination!,
          duration: duration,
          travellers: travellers,
          budget: parsedBudget,
          travelStyle: travelStyle,
          interests: selectedInterests.toList(),
        ),
      ),
    );
  }

  Widget sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: plannerPrimary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: plannerMuted,
          ),
        ),
      ],
    );
  }

  Widget counter({
    required String title,
    required String subtitle,
    required int value,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: plannerPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: plannerMuted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              InkWell(
                onTap: onMinus,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: plannerBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.remove,
                    size: 18,
                    color: plannerPrimary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: plannerPrimary,
                  ),
                ),
              ),
              InkWell(
                onTap: onPlus,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: plannerAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add,
                    size: 18,
                    color: plannerAccent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildInterests() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: interests.map((interest) {
        final bool isSelected =
        selectedInterests.contains(interest);

        return FilterChip(
          label: Text(interest),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              if (selected) {
                selectedInterests.add(interest);
              } else {
                selectedInterests.remove(interest);
              }
            });
          },
          backgroundColor: Colors.white,
          selectedColor: plannerAccent.withValues(alpha: 0.15),
          checkmarkColor: plannerAccent,
          labelStyle: TextStyle(
            color: isSelected ? plannerPrimary : plannerMuted,
            fontWeight:
            isSelected ? FontWeight.w600 : FontWeight.w400,
            fontSize: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected
                  ? plannerAccent
                  : const Color(0xFFE5E9E8),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget buildTravelStyle() {
    final List<String> styles = [
      'Relaxed',
      'Balanced',
      'Adventure',
    ];

    return Row(
      children: styles.map((style) {
        final bool isSelected = travelStyle == style;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                setState(() {
                  travelStyle = style;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? plannerPrimary
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? plannerPrimary
                        : const Color(0xFFE5E9E8),
                  ),
                ),
                child: Text(
                  style,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : plannerMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: plannerBackground,
      appBar: AppBar(
        backgroundColor: plannerBackground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: plannerPrimary,
          ),
        ),
        title: const Text(
          'AI Trip Planner',
          style: TextStyle(
            color: plannerPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: plannerPrimary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Plan your next journey',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tell us your preferences and let Safarivo '
                        'build a personalized travel plan.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            sectionTitle(
              'Destination',
              'Where do you want to explore?',
            ),

            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: const Color(0xFFE5E9E8),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedDestination,
                  isExpanded: true,
                  hint: const Text('Select destination'),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: plannerPrimary,
                  ),
                  items: destinations.map((destination) {
                    return DropdownMenuItem<String>(
                      value: destination,
                      child: Text(destination),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedDestination = value;
                    });
                  },
                ),
              ),
            ),

            const SizedBox(height: 24),

            sectionTitle(
              'Trip details',
              'Customize your journey',
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: counter(
                    title: 'Duration',
                    subtitle: 'Days',
                    value: duration,
                    onMinus: () {
                      if (duration > 1) {
                        setState(() => duration--);
                      }
                    },
                    onPlus: () {
                      if (duration < 30) {
                        setState(() => duration++);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: counter(
                    title: 'Travellers',
                    subtitle: 'People',
                    value: travellers,
                    onMinus: () {
                      if (travellers > 1) {
                        setState(() => travellers--);
                      }
                    },
                    onPlus: () {
                      if (travellers < 20) {
                        setState(() => travellers++);
                      }
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            sectionTitle(
              'Total budget',
              'Enter your budget for all travellers',
            ),

            const SizedBox(height: 12),

            TextField(
              controller: budgetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 50000',
                prefixText: 'Rs. ',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color: Color(0xFFE5E9E8),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color: Color(0xFFE5E9E8),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color: plannerAccent,
                    width: 1.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            sectionTitle(
              'Travel style',
              'Choose how you like to travel',
            ),

            const SizedBox(height: 12),

            buildTravelStyle(),

            const SizedBox(height: 24),

            sectionTitle(
              'Your interests',
              'Select what you enjoy doing',
            ),

            const SizedBox(height: 12),

            buildInterests(),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: generateTrip,
                style: ElevatedButton.styleFrom(
                  backgroundColor: plannerAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_awesome, size: 19),
                    SizedBox(width: 10),
                    Text(
                      'Generate My Trip',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Center(
              child: Text(
                'Your journey, personalized by Safarivo',
                style: TextStyle(
                  color: plannerMuted,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
