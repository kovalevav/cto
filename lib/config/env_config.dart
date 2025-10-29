enum Environment { dev, staging, prod }

class EnvConfig {
  final Environment environment;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final bool enableLogging;

  const EnvConfig({
    required this.environment,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.enableLogging = false,
  });

  factory EnvConfig.dev() {
    return const EnvConfig(
      environment: Environment.dev,
      supabaseUrl: 'https://your-dev-project.supabase.co',
      supabaseAnonKey: 'your-dev-anon-key',
      enableLogging: true,
    );
  }

  factory EnvConfig.staging() {
    return const EnvConfig(
      environment: Environment.staging,
      supabaseUrl: 'https://your-staging-project.supabase.co',
      supabaseAnonKey: 'your-staging-anon-key',
      enableLogging: true,
    );
  }

  factory EnvConfig.prod() {
    return const EnvConfig(
      environment: Environment.prod,
      supabaseUrl: 'https://your-prod-project.supabase.co',
      supabaseAnonKey: 'your-prod-anon-key',
      enableLogging: false,
    );
  }

  static EnvConfig current = EnvConfig.dev();
}
