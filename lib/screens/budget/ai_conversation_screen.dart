import 'package:flutter/material.dart';

import '../booking/booking_screen.dart';
import '../../theme/app_theme.dart';
import '../../services/python_ai_service.dart';

class AIConversationScreen extends StatefulWidget {
  const AIConversationScreen({super.key});

  @override
  State<AIConversationScreen> createState() => _AIConversationScreenState();
}

class _AIConversationScreenState extends State<AIConversationScreen> {
  final TextEditingController messageController = TextEditingController();

  final ScrollController scrollController = ScrollController();

  bool isLoading = false;

  final List<Map<String, dynamic>> messages = [];

  @override
  void initState() {
    super.initState();
  }

  Map<String, dynamic> _assistantMessage(Map<String, dynamic> result) {
    final estimate = result['budget_estimate'];
    final itinerary = result['itinerary'];
    var text = result['message']?.toString() ?? 'No response received.';
    if (itinerary is Map && itinerary['schedule'] is List) {
      text =
          'Here is your ${itinerary['days']}-day ${itinerary['destination']} itinerary.';
    } else if (estimate is Map) {
      text = 'Here are the trained AI’s budget estimates for your trip.';
    }
    return {
      'text': text,
      'isUser': false,
      'options': result['options'] ?? [],
      'recommendations': result['recommendations'] ?? [],
      'progress': result['progress'],
      'budgetEstimate': estimate,
      'itinerary': itinerary,
    };
  }

  Future<void> _startNewTrip() async {
    setState(() {
      messages.clear();
      isLoading = true;
    });
    try {
      await PythonAIService.resetConversation();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not start a new trip. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> sendMessage([String? suggestedText]) async {
    final text = (suggestedText ?? messageController.text).trim();

    if (text.isEmpty || isLoading) return;

    setState(() {
      messages.add({'text': text, 'isUser': true});
      isLoading = true;
    });

    messageController.clear();
    scrollToBottom();

    try {
      final result = await PythonAIService.sendMessage(text);

      if (!mounted) return;

      setState(() {
        messages.add(_assistantMessage(result));
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        messages.add({'text': 'Connection error:\n$e', 'isUser': false});
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        scrollToBottom();
      }
    }
  }

  String _plainText(String value) =>
      value.replaceAll('**', '').replaceAll('`', '').replaceAll('*', '');

  String _formatPkr(dynamic value) {
    final amount = num.tryParse('$value');
    if (amount == null) return '$value';
    return amount.round().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]},',
    );
  }

  Map<String, String> _bookingTour(Map package) {
    final destination = package['destination']?.toString() ?? 'Tour Package';
    final days = int.tryParse(package['days']?.toString() ?? '') ?? 1;
    final price =
        int.tryParse(package['price_per_person']?.toString() ?? '') ?? 0;
    return {
      'id':
          'ai-${destination.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}-${days}d',
      'name': '$destination Getaway',
      'location': destination,
      'country': 'Pakistan',
      'duration': '$days Days',
      'durationDays': '$days',
      'durationNights': '${days > 0 ? days - 1 : 0}',
      'price': 'PKR ${_formatPkr(price)}',
      'pricePerPerson': '$price',
      'rating': '5.0',
      'reviewsCount': '0',
      'category': 'AI Recommendation',
      'tagline': 'Personalized Safarivo AI package',
      'isRecommended': 'true',
      'interests': (package['matched_interests'] as List? ?? []).join(', '),
      'image': '',
    };
  }

  void _bookRecommendation(Map package) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScreen(tour: _bookingTour(package)),
      ),
    );
  }

  Widget buildMessage(Map<String, dynamic> message) {
    final bool isUser = message['isUser'] == true;

    final List options = message['options'] is List ? message['options'] : [];

    final List recommendations = message['recommendations'] is List
        ? message['recommendations']
        : [];
    final progress = message['progress'] is Map
        ? message['progress'] as Map
        : null;
    final budgetEstimate = message['budgetEstimate'] is Map
        ? message['budgetEstimate'] as Map
        : null;
    final itinerary = message['itinerary'] is Map
        ? message['itinerary'] as Map
        : null;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.88,
        ),
        margin: const EdgeInsets.only(bottom: 20),
        padding: isUser
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
            : EdgeInsets.zero,
        decoration: isUser
            ? BoxDecoration(
                color: AppColors.forestGreen,
                borderRadius: BorderRadius.circular(20)
                    .copyWith(bottomRight: const Radius.circular(6)),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isUser
                  ? message['text']?.toString() ?? ''
                  : _plainText(message['text']?.toString() ?? ''),
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: isUser ? Colors.white : AppColors.forestGreen,
              ),
            ),

            if (!isUser && progress != null && progress['total'] != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        minHeight: 5,
                        value:
                            ((progress['percent'] as num?)?.toDouble() ?? 0) /
                            100,
                        backgroundColor: AppColors.lightGreenPill,
                        color: AppColors.emerald,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${progress['completed']}/${progress['total']} trip details',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],

            // Clickable options
            if (!isUser && options.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: options.map<Widget>((option) {
                  final label = option['label']?.toString() ?? '';
                  final value = option['value']?.toString() ?? '';

                  return ActionChip(
                    label: Text(label),
                    labelStyle: const TextStyle(
                      color: AppColors.forestGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: const StadiumBorder(),
                    onPressed: isLoading || value.isEmpty
                        ? null
                        : () => sendMessage(value),
                  );
                }).toList(),
              ),
            ],

            // Tour recommendation cards
            if (!isUser && recommendations.isNotEmpty) ...[
              const SizedBox(height: 14),

              const Text(
                'Recommended Packages',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forestGreen,
                ),
              ),

              const SizedBox(height: 10),

              ...recommendations.whereType<Map>().map<Widget>((package) {
                final interests = (package['matched_interests'] as List? ?? [])
                    .join(', ');

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        package['destination']?.toString() ?? 'Tour Package',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forestGreen,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${package['days']} Days',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Per person: PKR ${_formatPkr(package['price_per_person'])}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.forestGreen,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        'Trip total: PKR ${_formatPkr(package['total_price'])}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emerald,
                        ),
                      ),

                      if (interests.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          'Activities: $interests',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _bookRecommendation(package),
                          icon: const Icon(Icons.event_available_outlined),
                          label: const Text('Select & book this package'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.forestGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            if (!isUser && budgetEstimate != null) ...[
              const SizedBox(height: 12),
              _buildBudgetEstimate(budgetEstimate),
            ],

            if (!isUser &&
                itinerary != null &&
                itinerary['schedule'] is List) ...[
              const SizedBox(height: 12),
              _buildItinerary(itinerary),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.emerald,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Safarivo AI is thinking...',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetEstimate(Map estimate) {
    const tiers = [
      ('budget', 'Budget'),
      ('standard', 'Standard'),
      ('luxury', 'Comfort'),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Estimated trip budget',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.forestGreen,
            ),
          ),
          const SizedBox(height: 8),
          for (final (key, title) in tiers)
            if (estimate[key] is Map)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    Text(
                      'PKR ${_formatPkr((estimate[key] as Map)['estimated_total_pkr'])}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.forestGreen,
                      ),
                    ),
                  ],
                ),
              ),
          if (estimate['standard'] is Map) ...[
            const Divider(height: 16),
            for (final (key, title) in const [
              ('transport_pkr', 'Transport'),
              ('accommodation_pkr', 'Stay'),
              ('food_pkr', 'Food'),
              ('other_pkr', 'Other'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      'PKR ${_formatPkr((estimate['standard'] as Map)[key])}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 4),
          const Text(
            'Estimates can change with travel dates and availability.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildItinerary(Map itinerary) {
    final schedule = itinerary['schedule'] as List;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${itinerary['days']} day ${itinerary['destination']} plan',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.forestGreen,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in schedule)
            if (item is Map)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.lightGreenPill,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${item['day']}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forestGreen,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${item['plan'] ?? item['title'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildWelcome() {
    const prompts = [
      'Plan a trip to Hunza',
      'Suggest a weekend getaway',
      'Help me plan within my budget',
    ];
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 48).clamp(0.0, double.infinity),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: const BoxDecoration(
                      color: AppColors.lightGreenPill,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.explore_rounded,
                      color: AppColors.emerald,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Plan your next escape',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Tell Safarivo AI where you want to go, or start with an idea.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 9,
                    runSpacing: 9,
                    children: prompts
                        .map(
                          (prompt) => ActionChip(
                            onPressed: isLoading
                                ? null
                                : () => sendMessage(prompt),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.cardBorder),
                            shape: const StadiumBorder(),
                            label: Text(
                              prompt,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: AppColors.forestGreen,
          ),
        ),
        title: const Text(
          'AI Chat',
          style: TextStyle(
            color: AppColors.forestGreen,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Start a new trip',
            onPressed: isLoading ? null : _startNewTrip,
            icon: const Icon(
              Icons.restart_alt_rounded,
              color: AppColors.forestGreen,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty && !isLoading
                ? _buildWelcome()
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    itemCount: messages.length + (isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (isLoading && index == messages.length) {
                        return buildTypingIndicator();
                      }
                      return buildMessage(messages[index]);
                    },
                  ),
          ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Container(
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.fromLTRB(16, 4, 5, 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => sendMessage(),
                        decoration: const InputDecoration(
                          hintText: 'Message Safarivo AI',
                          hintStyle: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: isLoading
                          ? AppColors.textSecondary
                          : AppColors.forestGreen,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: isLoading ? null : () => sendMessage(),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: isLoading
                                ? const SizedBox(
                                    width: 19,
                                    height: 19,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_upward_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
