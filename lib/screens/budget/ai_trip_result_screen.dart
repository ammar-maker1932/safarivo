
import 'package:flutter/material.dart';

const Color plannerPrimary = Color(0xFF102C35);
const Color plannerAccent = Color(0xFF18A999);
const Color plannerBackground = Color(0xFFF7F7F2);
const Color plannerMuted = Color(0xFF778387);

class AITripResultScreen extends StatelessWidget {
  final String destination;
  final int duration;
  final int travellers;
  final double budget;
  final String travelStyle;
  final List<String> interests;

  const AITripResultScreen({
    super.key,
    required this.destination,
    required this.duration,
    required this.travellers,
    required this.budget,
    required this.travelStyle,
    required this.interests,
  });

  List<List<String>> generateActivities() {
    final activities = <List<String>>[];

    final selectedActivities = <String>[];

    if (interests.contains('Nature')) {
      selectedActivities.add('Explore scenic natural locations');
    }

    if (interests.contains('Mountains')) {
      selectedActivities.add('Explore mountain viewpoints');
    }

    if (interests.contains('Adventure')) {
      selectedActivities.add('Try a suitable adventure activity');
    }

    if (interests.contains('Lakes')) {
      selectedActivities.add('Visit nearby lakes');
    }

    if (interests.contains('Photography')) {
      selectedActivities.add('Photography and scenic exploration');
    }

    if (interests.contains('Camping')) {
      selectedActivities.add('Explore camping spots');
    }

    if (interests.contains('Hiking')) {
      selectedActivities.add('Explore a suitable hiking trail');
    }

    if (interests.contains('Relaxation')) {
      selectedActivities.add('Relax and enjoy the surroundings');
    }

    if (selectedActivities.isEmpty) {
      selectedActivities.add('Explore the local surroundings');
    }

    for (int i = 0; i < duration; i++) {
      if (duration == 1) {
        activities.add([
          'Explore $destination',
          'Enjoy local food and sightseeing',
          'Return and relax',
        ]);
      } else if (i == 0) {
        activities.add([
          'Arrival at $destination',
          'Check-in and rest',
          'Explore nearby places',
        ]);
      } else if (i == duration - 1) {
        activities.add([
          'Breakfast and check-out',
          'Explore a nearby attraction',
          'Departure from $destination',
        ]);
      } else {
        final first = selectedActivities[i % selectedActivities.length];
        final second = selectedActivities[
        (i + 1) % selectedActivities.length];

        if (travelStyle == 'Relaxed') {
          activities.add([
            first,
            'Leisure time and local food',
            'Relax and enjoy the surroundings',
          ]);
        } else if (travelStyle == 'Adventure') {
          activities.add([
            first,
            second,
            'Explore more local attractions',
          ]);
        } else {
          activities.add([
            first,
            second,
            'Evening leisure and local food',
          ]);
        }
      }
    }

    return activities;
  }

  @override
  Widget build(BuildContext context) {
    final plans = generateActivities();

    return Scaffold(
      backgroundColor: plannerBackground,
      appBar: AppBar(
        backgroundColor: plannerBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: plannerPrimary,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Your Trip Plan',
          style: TextStyle(
            color: plannerPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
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
                  const Icon(
                    Icons.travel_explore,
                    color: plannerAccent,
                    size: 30,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    destination,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$duration Days  •  $travellers Travellers',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: plannerAccent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$travelStyle Travel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Budget Overview',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: plannerPrimary,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E9E8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your total trip budget',
                    style: TextStyle(
                      fontSize: 12,
                      color: plannerMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rs. ${budget.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: plannerPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$travellers travellers • $duration days',
                    style: const TextStyle(
                      fontSize: 13,
                      color: plannerMuted,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Your Daily Itinerary',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: plannerPrimary,
              ),
            ),

            const SizedBox(height: 16),

            ...List.generate(duration, (index) {
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFE5E9E8),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: plannerAccent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: plannerAccent,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Day ${index + 1}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: plannerPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ...plans[index].map((activity) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              color: plannerAccent,
                              size: 19,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                activity,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: plannerPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),

            const SizedBox(height: 8),

            const Text(
              'Selected Interests',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: plannerPrimary,
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: interests.map((interest) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: plannerAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    interest,
                    style: const TextStyle(
                      color: plannerPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white,
              ),
              child: const Text(
                'This itinerary is a generated planning prototype. '
                    'Travel times, attraction availability and actual '
                    'costs have not been verified.',
                style: TextStyle(
                  color: plannerMuted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
