/// Publishable key memang dibuat untuk dipasang di aplikasi klien;
/// hak akses dijaga oleh Row Level Security di database.
/// Jangan pernah menaruh secret / service_role key di sini.
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://vctpvfmnpsghowqduyxx.supabase.co',
);

const supabaseKey = String.fromEnvironment(
  'SUPABASE_KEY',
  defaultValue: 'sb_publishable_rtcBbm5H-9zdLkebS5fbIg_e6sbSVBF',
);
