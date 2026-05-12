import 'package:flutter/material.dart';
import '../models/opportunity.dart';

/// Enhanced rule-based recommendation engine — 7 scoring dimensions.
///
/// Total: 100 pts
///   [30] Category match        — primary cause compass alignment
///   [15] Multi-tag bonus       — matches more than one compass cause
///   [15] Availability fit      — spots remaining (social proof signal)
///   [15] Timing urgency        — sooner events score higher
///   [10] Difficulty alignment  — matches user experience level
///   [10] Commitment fit        — hours match user preference
///   [ 5] Popularity signal     — trending / highly registered events
///
/// Extended helpers:
///   label(score)      — human-readable fit description
///   badge(score)      — emoji badge for the score tier
///   scoreColor(score) — color for the match percentage chip
///   recommend(...)    — returns top-N sorted recommendations with scores
class MatchScoreEngine {
  const MatchScoreEngine._();

  // ── Main scoring function ────────────────────────────────────────────────────
  static int compute(
    Opportunity opp,
    List<String> compassTags, {
    double totalHours = 0,       // user's cumulative hours → difficulty level
    int totalEvents = 0,         // user's event count
    double preferredHours = 0,   // 0 = no preference
  }) {
    int score = 0;

    // [1] Category match — 30 pts for primary match
    final categoryMatch = compassTags.any((t) =>
        t.toLowerCase() == opp.category.toLowerCase() ||
        opp.category.toLowerCase().contains(t.toLowerCase()) ||
        t.toLowerCase().contains(opp.category.toLowerCase()));
    if (categoryMatch) score += 30;

    // [2] Multi-tag bonus — up to 15 pts when ≥2 compass categories match
    //     (e.g., user picked Environment + Education and opp is cross-listed)
    final matchingTags = compassTags.where((t) =>
        opp.category.toLowerCase().contains(t.toLowerCase()) ||
        opp.title.toLowerCase().contains(t.toLowerCase()) ||
        opp.organization.toLowerCase().contains(t.toLowerCase()) ||
        opp.description.toLowerCase().contains(t.toLowerCase())).length;
    if (matchingTags >= 3) {
      score += 15;
    } else if (matchingTags == 2) {
      score += 10;
    } else if (matchingTags == 1 && !categoryMatch) {
      score += 5; // keyword-level partial match
    }

    // [3] Availability — 0–15 pts (more open spots = fresher opportunity)
    if (!opp.isFull && opp.totalSpots > 0) {
      final ratio = opp.availableSpots / opp.totalSpots;
      // Sweet spot: 20–70% fill rate — high enough to seem popular,
      // low enough to still have room.
      if (ratio >= 0.20 && ratio <= 0.70) {
        score += 15;
      } else if (ratio > 0.70) {
        score += 10; // mostly empty — less social proof
      } else if (ratio > 0.05) {
        score += 12; // almost full — urgency boost
      }
    }

    // [4] Timing urgency — 0–15 pts (closer events score higher)
    final daysUntil = opp.date.difference(DateTime.now()).inDays;
    if (daysUntil < 0) {
      // Past event — no score
    } else if (daysUntil <= 3) {
      score += 15; // happening this weekend
    } else if (daysUntil <= 7) {
      score += 12;
    } else if (daysUntil <= 14) {
      score += 8;
    } else if (daysUntil <= 30) {
      score += 5;
    } else {
      score += 2; // far future — still worth showing
    }

    // [5] Difficulty alignment — 0–10 pts
    //     Inferred experience: beginner < 10h, intermediate 10–50h, advanced >50h
    final userLevel = totalHours < 10
        ? 'Beginner'
        : totalHours < 50
            ? 'Intermediate'
            : 'Advanced';

    if (opp.difficulty == userLevel) {
      score += 10; // perfect difficulty match
    } else if ((userLevel == 'Intermediate' && opp.difficulty == 'Beginner') ||
        (userLevel == 'Advanced' && opp.difficulty == 'Intermediate')) {
      score += 6; // one step below — comfortable stretch
    } else if (userLevel == 'Beginner' && opp.difficulty == 'Intermediate') {
      score += 4; // stretch goal — still positive
    }
    // Advanced for Beginner = 0 pts (not recommended)

    // [6] Commitment fit — 0–10 pts
    if (preferredHours > 0) {
      final diff = (opp.hoursCommitment - preferredHours).abs();
      if (diff <= 0.5) score += 10;
      else if (diff <= 1.5) score += 7;
      else if (diff <= 3.0) score += 3;
    } else {
      // No explicit preference: default mid-commitment gets slight boost
      if (opp.hoursCommitment >= 2.0 && opp.hoursCommitment <= 5.0) {
        score += 6;
      } else {
        score += 3;
      }
    }

    // [7] Popularity signal — 0–5 pts
    //     Featured events + high registration density = trending
    if (opp.featured) score += 3;
    if (opp.totalSpots > 0) {
      final fillRate = opp.registeredCount / opp.totalSpots;
      if (fillRate >= 0.4) score += 2; // over 40% registered = trending
    }

    return score.clamp(0, 100);
  }

  // ── Convenience: sort and return top-N recommendations ─────────────────────
  static List<({Opportunity opp, int score})> recommend({
    required List<Opportunity> opportunities,
    required List<String> compassTags,
    double totalHours = 0,
    int totalEvents = 0,
    double preferredHours = 0,
    int limit = 10,
  }) {
    final scored = opportunities
        .where((o) => !o.isFull && o.date.isAfter(DateTime.now()))
        .map((o) => (
              opp: o,
              score: compute(
                o,
                compassTags,
                totalHours: totalHours,
                totalEvents: totalEvents,
                preferredHours: preferredHours,
              ),
            ))
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).toList();
  }

  // ── Display helpers ──────────────────────────────────────────────────────────
  static String label(int score) {
    if (score >= 85) return 'Perfect match';
    if (score >= 70) return 'Excellent match';
    if (score >= 55) return 'Good match';
    if (score >= 40) return 'Fair match';
    if (score >= 25) return 'Worth exploring';
    return '';
  }

  static String badge(int score) {
    if (score >= 85) return '🎯';
    if (score >= 70) return '⭐';
    if (score >= 55) return '✓';
    return '';
  }

  static Color scoreColor(int score) {
    if (score >= 85) return const Color(0xFF10B981); // emerald
    if (score >= 70) return const Color(0xFF3B82F6); // blue
    if (score >= 55) return const Color(0xFFF59E0B); // amber
    if (score >= 40) return const Color(0xFFFF9800); // orange
    return const Color(0xFF9E9E9E);                  // grey
  }

  /// Returns a short insight explaining WHY this score is high.
  static String insight(Opportunity opp, List<String> compassTags, int score) {
    if (score >= 70 && compassTags.contains(opp.category)) {
      return 'Matches your ${opp.category} interest';
    }
    final days = opp.date.difference(DateTime.now()).inDays;
    if (days <= 5) return 'Happening in $days days — act fast!';
    if (opp.featured) return 'Featured this week';
    if (opp.availableSpots <= 3) return 'Only ${opp.availableSpots} spots left!';
    return 'Recommended for you';
  }
}
