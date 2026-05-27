import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static late final SupabaseClient client;

  static Future<void> initialize() async {
    // Load environment variables first
    await dotenv.load(fileName: '.env');

    final url = dotenv.get('SUPABASE_URL');
    final anonKey = dotenv.get('SUPABASE_ANON_KEY');

    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );

    client = Supabase.instance.client;
  }
}