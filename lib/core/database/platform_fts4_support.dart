import 'platform_fts4_support_native.dart'
    if (dart.library.js_interop) 'platform_fts4_support_web.dart' as impl;

bool get platformSupportsFts4 => impl.supportsFts4;
