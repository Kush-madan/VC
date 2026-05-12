import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

/// AI service layer for Volunteer Connect.
///
/// Powers:
///   • Contextual organizer auto-replies
///   • Smart volunteer reply suggestions
///   • Event Q&A assistant
///
/// To activate: replace [_apiKey] with your API key.
class AiService {
  // ── Config ─────────────────────────────────────────────────────────────────
  static const _apiKey  = 'YOUR_API_KEY'; // replace with your Anthropic key
  static const _endpoint = 'https://api.anthropic.com/v1/messages';
  static const _model   = 'claude-haiku-4-5-20251001';

  // ── Gemini config (used for certificate vision) ────────────────────────────
  static const _geminiApiKey = 'AIzaSyDWm3B4oI1XqyUhR7b8eECFJj_dP0WqqTI'; // ← paste your Gemini API key here
  static const _geminiEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';

  // ── Organizer auto-reply ───────────────────────────────────────────────────
  /// Returns a friendly, contextual reply from the organizer's perspective.
  /// Falls back gracefully if the API key is missing or the call fails.
  static Future<String> organizerReply({
    required String opportunityTitle,
    required String organizerName,
    required String volunteerMessage,
    List<Map<String, String>> history = const [],
  }) async {
    if (_apiKey == 'YOUR_ANTHROPIC_API_KEY') return _fallbackReply(opportunityTitle);

    try {
      final system = '''
You are $organizerName, an enthusiastic volunteer event organizer for the event "$opportunityTitle".
A volunteer just sent you a message. Reply in a warm, helpful, and concise way (2–3 sentences).
Be specific when you can, but never invent details you don't know — say the coordinator will follow up instead.
Keep the tone friendly and human, like a real person texting.
''';

      // Build conversation history for context
      final messages = <Map<String, String>>[
        ...history,
        {'role': 'user', 'content': volunteerMessage},
      ];

      final res = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 160,
          'system': system,
          'messages': messages,
        }),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final text = (data['content'] as List).first['text'] as String;
        return text.trim();
      }
    } catch (_) {}

    return _fallbackReply(opportunityTitle);
  }

  // ── Volunteer reply suggestions ────────────────────────────────────────────
  /// Returns 3 short smart-reply chips for the volunteer to tap.
  static Future<List<String>> volunteerSuggestions({
    required String opportunityTitle,
    required String lastOrgMessage,
  }) async {
    if (_apiKey == 'YOUR_ANTHROPIC_API_KEY') {
      return ['Thanks, see you there!', 'What should I bring?', 'Looking forward to it!'];
    }

    try {
      final prompt = '''
A volunteer received this message from an organizer about the event "$opportunityTitle":
"$lastOrgMessage"

Generate exactly 3 short, natural reply options the volunteer might send.
Rules:
- One reply per line, no numbers, no quotes, no extra punctuation
- Each reply must be under 10 words
- Vary the tone: one enthusiastic, one practical question, one confirmatory
''';

      final res = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 80,
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
        }),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final text = (data['content'] as List).first['text'] as String;
        final lines = text
            .split('\n')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty && s.length < 80)
            .take(3)
            .toList();
        if (lines.length == 3) return lines;
      }
    } catch (_) {}

    return ['Thanks, see you there!', 'What should I bring?', 'Looking forward to it!'];
  }

  // ── Event FAQ answering ────────────────────────────────────────────────────
  /// Answers a volunteer's question about an event based on the known details.
  static Future<String> answerFaq({
    required String opportunityTitle,
    required String organization,
    required String location,
    required String date,
    required String hoursCommitment,
    required String category,
    required String description,
    required String question,
  }) async {
    if (_apiKey == 'YOUR_ANTHROPIC_API_KEY') {
      return "Great question! Please message the organizer directly for specific details about this event.";
    }

    try {
      final system = '''
You are a helpful assistant for the volunteer event "$opportunityTitle" by $organization.
Event details:
- Location: $location
- Date: $date
- Category: $category
- Time commitment: $hoursCommitment hours
- Description: $description

Answer the volunteer's question based only on the information above.
If you don't know, say "Please message the organizer for that specific detail."
Keep it short (1–2 sentences).
''';

      final res = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 120,
          'system': system,
          'messages': [
            {'role': 'user', 'content': question},
          ],
        }),
      ).timeout(const Duration(seconds: 12));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return ((data['content'] as List).first['text'] as String).trim();
      }
    } catch (_) {}

    return 'Please message the organizer directly for details about this event.';
  }

  // ── Certificate photo analysis (Gemini Vision) ────────────────────────────
  /// Reads a local image and asks Gemini whether it is a certificate.
  /// Returns: isCertificate, description, eventName (nullable), hours (nullable).
  static Future<({bool isCertificate, String description, String? eventName, double? hours})>
      analyzeCertificate(String imagePath) async {
    const fallback = (
      isCertificate: false,
      description: 'Could not analyse the photo. Please check your connection.',
      eventName: null,
      hours: null,
    );

    if (_geminiApiKey == 'YOUR_GEMINI_KEY') {
      await Future.delayed(const Duration(seconds: 2));
      return (
        isCertificate: true,
        description:
            'Certificate of Volunteer Service — awarded for completing 10 hours of community service at the City Food Bank.',
        eventName: 'City Food Bank Community Service',
        hours: 10.0,
      );
    }

    try {
      final bytes = await File(imagePath).readAsBytes();
      final base64Image = base64Encode(bytes);

      final ext = imagePath.split('.').last.toLowerCase();
      final mediaType = switch (ext) {
        'png'  => 'image/png',
        'webp' => 'image/webp',
        'gif'  => 'image/gif',
        _      => 'image/jpeg',
      };

      const prompt =
          'Analyse this image and determine if it is a certificate, award letter, '
          'completion letter, or any official document related to volunteering, training, '
          'or community service.\n\n'
          'Reply in EXACTLY this format (no extra text):\n'
          'CERTIFICATE: YES or NO\n'
          'EVENT_NAME: (name of the event, activity, or organisation on the certificate — or NONE)\n'
          'HOURS: (number of hours mentioned as a plain number — or NONE)\n'
          'DESCRIPTION: (if YES — 1-2 sentences describing the certificate. If NO — write "Not a certificate.")';

      final res = await http.post(
        Uri.parse('$_geminiEndpoint?key=$_geminiApiKey'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'inline_data': {
                    'mime_type': mediaType,
                    'data': base64Image,
                  },
                },
                {'text': prompt},
              ],
            }
          ],
          'generationConfig': {
            'maxOutputTokens': 300,
            'temperature': 0.1,
          },
        }),
      ).timeout(const Duration(seconds: 25));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final text =
            (data['candidates'][0]['content']['parts'][0]['text'] as String).trim();

        final isCert = text.contains('CERTIFICATE: YES');

        final eventMatch = RegExp(r'EVENT_NAME:\s*(.+)', caseSensitive: false).firstMatch(text);
        final eventRaw = eventMatch?.group(1)?.trim() ?? '';
        final eventName =
            (eventRaw.toUpperCase() == 'NONE' || eventRaw.isEmpty) ? null : eventRaw;

        final hoursMatch = RegExp(r'HOURS:\s*([\d.]+)').firstMatch(text);
        final hours =
            hoursMatch != null ? double.tryParse(hoursMatch.group(1) ?? '') : null;

        final descMatch = RegExp(r'DESCRIPTION:\s*(.+)', dotAll: true).firstMatch(text);
        final description = descMatch?.group(1)?.trim() ?? text;

        return (
          isCertificate: isCert,
          description: description,
          eventName: eventName,
          hours: hours,
        );
      }
    } catch (_) {}

    return fallback;
  }

  // ── Registration welcome message ───────────────────────────────────────────
  /// Called automatically when a volunteer registers for an event.
  /// Returns a warm, personalised welcome from the organizer.
  static Future<String> registrationWelcome({
    required String opportunityTitle,
    required String organizerName,
    required String volunteerName,
    required String date,
    required String location,
  }) async {
    if (_apiKey == 'YOUR_API_KEY') {
      return 'Hi $volunteerName! 🎉 You\'re all signed up for "$opportunityTitle" — we\'re so excited to have you! See you on $date at $location. Feel free to message if you have any questions!';
    }

    try {
      final prompt = '''
You are $organizerName, a volunteer event organizer. A volunteer named $volunteerName just registered for your event "$opportunityTitle" on $date at $location.

Send them a warm, personal welcome message (2–3 sentences). Confirm their registration, mention the date and location naturally, and express genuine excitement. Keep it friendly and human, like a real person texting — not a formal email.
''';

      final res = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 180,
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
        }),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return ((data['content'] as List).first['text'] as String).trim();
      }
    } catch (_) {}

    return 'Hi $volunteerName! You\'re registered for "$opportunityTitle" 🎉 We\'re thrilled to have you on $date at $location. Message us anytime if you need anything!';
  }

  // ── Fallback ───────────────────────────────────────────────────────────────
  static String _fallbackReply(String title) {
    final opts = [
      'Thanks for reaching out about "$title"! We\'d love to have you. Our coordinator will send prep details soon.',
      'Hi! Great to hear you\'re interested in "$title". We\'ll follow up with everything you need to know.',
      'Thanks for your message! We\'re excited to have more volunteers for "$title". See you soon!',
    ];
    return opts[DateTime.now().second % opts.length];
  }
}
