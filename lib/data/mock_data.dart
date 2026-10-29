import 'package:flutter/material.dart';

import '../models/job.dart';
import '../models/trust_tier.dart';

/// Abhi backend nahi hai, isliye designs mein dummy (mock) data use ho raha hai.
/// Jab backend ready hoga to is file ki jagah API calls aa jayengi.
class MockData {
  MockData._();

  // ---------- Current user ----------
  static const String userName = 'Ali Raza';
  static const String userInitials = 'AR';
  static const String university = 'COMSATS University Islamabad';
  static const String degree = 'BS Software Engineering';
  static const int graduationYear = 2028;
  static const TrustTier userTier = TrustTier.activeMember;
  static const int monthsActive = 7; // Verified Pro ke liye 12 chahiye
  static const int gigsCompleted = 14;
  static const double rating = 4.8;
  static const int repeatClients = 0; // Verified Pro ke liye kam az kam 1
  static const List<String> userSkills = [
    'Flutter',
    'Dart',
    'Firebase',
    'UI Design',
    'Figma',
    'REST APIs',
  ];

  // ---------- Categories ----------
  static const List<String> categories = [
    'All',
    'Design',
    'Development',
    'Writing',
    'Video',
    'Marketing',
  ];

  static const List<String> universities = [
    'COMSATS University Islamabad',
    'NUST',
    'FAST-NUCES',
    'LUMS',
    'UET Lahore',
    'GIKI',
    'University of the Punjab',
    'Other',
  ];

  // ---------- Jobs ----------
  static const Color _pink = Color(0xFFE8618C);
  static const Color _blue = Color(0xFF2F7DF6);
  static const Color _orange = Color(0xFFF08A24);
  static const Color _purple = Color(0xFF7C5CFA);
  static const Color _teal = Color(0xFF12A58A);

  static const List<Job> jobs = [
    // ----- Gigs -----
    Job(
      id: 'g1',
      title: 'Logo & Brand Kit for a Cafe',
      clientName: 'Brew & Co.',
      type: JobType.gig,
      category: 'Design',
      budgetMin: 8000,
      budgetMax: 12000,
      fairMin: 9000,
      fairMax: 14000,
      deadline: '5 days',
      postedAgo: '2h ago',
      proposals: 6,
      matchPercent: 94,
      icon: Icons.brush_rounded,
      color: _pink,
      skills: ['Illustrator', 'Branding', 'Figma'],
      description:
          'We are opening a small cafe in Islamabad and need a clean, modern '
          'logo with a simple brand kit: colors, fonts and 2 social media '
          'templates. Final files should be delivered in PNG and SVG.',
    ),
    Job(
      id: 'g2',
      title: 'Flutter App for a Gym Tracker',
      clientName: 'FitZone Lahore',
      type: JobType.gig,
      category: 'Development',
      budgetMin: 25000,
      budgetMax: 35000,
      fairMin: 32000,
      fairMax: 45000,
      deadline: '3 weeks',
      postedAgo: '5h ago',
      proposals: 11,
      matchPercent: 91,
      verifiedProOnly: true,
      icon: Icons.phone_android_rounded,
      color: _blue,
      skills: ['Flutter', 'Firebase', 'UI Design'],
      description:
          'Looking for a Flutter developer to build a member workout tracker '
          'with login, workout plans, progress charts and push notifications. '
          'Designs will be shared after we start.',
    ),
    Job(
      id: 'g3',
      title: 'Urdu Blog Articles (10 posts)',
      clientName: 'Daastan Media',
      type: JobType.gig,
      category: 'Writing',
      budgetMin: 6000,
      budgetMax: 9000,
      fairMin: 6000,
      fairMax: 9500,
      deadline: '10 days',
      postedAgo: 'Yesterday',
      proposals: 4,
      matchPercent: 82,
      icon: Icons.edit_note_rounded,
      color: _orange,
      skills: ['Urdu Writing', 'Research', 'SEO'],
      description:
          'We need 10 original Urdu articles (600-800 words each) on student '
          'life, careers and technology. Content must be plagiarism free.',
    ),
    Job(
      id: 'g4',
      title: 'Instagram Reels Editing',
      clientName: 'StyleHub',
      type: JobType.gig,
      category: 'Video',
      budgetMin: 10000,
      budgetMax: 15000,
      fairMin: 9000,
      fairMax: 14000,
      deadline: '1 week',
      postedAgo: '1 day ago',
      proposals: 8,
      matchPercent: 77,
      icon: Icons.movie_creation_rounded,
      color: _purple,
      skills: ['Premiere Pro', 'CapCut', 'Motion'],
      description:
          'Edit 12 short fashion reels with trending audio, captions and '
          'smooth transitions. Raw footage will be shared on Google Drive.',
    ),

    // ----- Fresher jobs -----
    Job(
      id: 'j1',
      title: 'Junior Frontend Developer (Fresher)',
      clientName: 'NovaSoft Pvt Ltd',
      type: JobType.job,
      category: 'Development',
      budgetMin: 50000,
      budgetMax: 70000,
      budgetNote: ' / month',
      fairMin: 45000,
      fairMax: 70000,
      deadline: 'Apply in 2 weeks',
      postedAgo: '3h ago',
      proposals: 23,
      matchPercent: 88,
      icon: Icons.code_rounded,
      color: _teal,
      skills: ['React', 'JavaScript', 'Git'],
      description:
          'Fresh graduates are welcome. You will work with a friendly team '
          'on real client websites and get mentoring from senior engineers. '
          'On-site in Islamabad, Monday to Friday.',
    ),
    Job(
      id: 'j2',
      title: 'Social Media Intern (Paid)',
      clientName: 'Bloom Agency',
      type: JobType.job,
      category: 'Marketing',
      budgetMin: 20000,
      budgetMax: 30000,
      budgetNote: ' / month',
      fairMin: 18000,
      fairMax: 30000,
      deadline: 'Apply in 1 week',
      postedAgo: '2 days ago',
      proposals: 31,
      matchPercent: 72,
      icon: Icons.campaign_rounded,
      color: _pink,
      skills: ['Canva', 'Copywriting', 'Instagram'],
      description:
          'A 3-month paid internship managing social media calendars and '
          'creating posts for local brands. Good chance of a full-time role.',
    ),

    // ----- Startups -----
    Job(
      id: 's1',
      title: 'Co-founder: Flutter Developer',
      clientName: 'EduSpark (student startup)',
      type: JobType.startup,
      category: 'Development',
      budgetMin: 0,
      budgetMax: 0,
      budgetLabel: 'Equity 10-15%',
      deadline: 'Open',
      postedAgo: '4h ago',
      proposals: 5,
      matchPercent: 90,
      icon: Icons.rocket_launch_rounded,
      color: _blue,
      skills: ['Flutter', 'Firebase', 'Teamwork'],
      description:
          'We are building a peer-tutoring app for university students and '
          'need a part-time technical co-founder. Equity available, flexible '
          'hours, weekly team meetup.',
    ),
    Job(
      id: 's2',
      title: 'UI/UX Designer for FoodShare App',
      clientName: 'FoodShare Team',
      type: JobType.startup,
      category: 'Design',
      budgetMin: 0,
      budgetMax: 0,
      budgetLabel: 'Equity + Stipend',
      deadline: 'Open',
      postedAgo: '1 day ago',
      proposals: 3,
      matchPercent: 85,
      verifiedProOnly: true,
      icon: Icons.volunteer_activism_rounded,
      color: _orange,
      skills: ['Figma', 'Prototyping', 'Research'],
      description:
          'A food-waste reduction startup is looking for a designer to own '
          'the full product design. Small monthly stipend plus equity.',
    ),
  ];
}
