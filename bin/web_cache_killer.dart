import 'dart:io';
import 'package:args/args.dart';
import 'package:web_cache_killer/web_cache_killer.dart';

Future<void> main(List<String> arguments) async {
  Logger logger = Logger(false);
  final parser = ArgParser()
    ..addFlag(
      'help',
      abbr: 'h',
      help: 'Show this help message',
      negatable: false,
    )
    ..addFlag(
      'version',
      abbr: 'v',
      help: 'Show version information',
      negatable: false,
    )
    ..addFlag(
      'auto-upload',
      help: 'Upload automatically without confirmation',
      defaultsTo: false,
    )
    ..addFlag(
      'no-zip',
      help: 'Skip zip creation (build only)',
      defaultsTo: false,
    )
    ..addOption(
      'name',
      help: 'Custom name for zip file (without .zip extension)',
      defaultsTo: 'web',
    )
    ..addFlag(
      'clean',
      help: 'Run flutter clean before building',
      defaultsTo: true,
    )
    ..addFlag('verbose', help: 'Show verbose output', defaultsTo: false)
    ..addFlag(
      'wasm',
      help: 'Build with WebAssembly support (adds --wasm flag)',
      defaultsTo: false,
    )
    ..addFlag(
      'profile',
      help: 'Build in profile mode instead of release',
      defaultsTo: false,
    )
    ..addFlag(
      'debug',
      help: 'Build in debug mode instead of release',
      defaultsTo: false,
    )
    ..addMultiOption(
      'build-arg',
      help: 'Additional custom arguments for flutter build web command',
      defaultsTo: [],
    );

  try {
    final results = parser.parse(arguments);

    // Show help
    if (results['help'] as bool) {
      _showHelp(parser);
      return;
    }

    // Show version
    if (results['version'] as bool) {
      _showVersion();
      return;
    }

    final autoUpload = results['auto-upload'] as bool;
    final noZip = results['no-zip'] as bool;
    final customName = results['name'] as String;
    final wasm = results['wasm'] as bool;
    final profile = results['profile'] as bool;
    final debug = results['debug'] as bool;
    final customBuildArgs = results['build-arg'] as List<String>;

    // Validate conflicting build modes
    int buildModeCount = 0;
    if (profile) buildModeCount++;
    if (debug) buildModeCount++;

    if (buildModeCount > 1) {
      logger.printError(
        'Error: Cannot use multiple build modes (--profile, --debug) together',
      );
      exit(1);
    }

    // Validate conflicting options
    if (noZip && autoUpload) {
      logger.printError('Error: Cannot use --auto-upload with --no-zip');
      exit(1);
    }

    // Build the build args list
    final buildArgs = <String>[];

    // Add build mode
    if (debug) {
      buildArgs.add('--debug');
    } else if (profile) {
      buildArgs.add('--profile');
    } else {
      buildArgs.add('--release'); // Default
    }

    // Add WASM support
    if (wasm) {
      buildArgs.add('--wasm');
    }

    // Add custom build args
    buildArgs.addAll(customBuildArgs);

    // Create configuration
    final config = Config(
      autoUpload: autoUpload,
      noZip: noZip,
      zipName: '$customName.zip',
      webDir: customName, // Use custom name for web directory too
      timestampFormat: 'milliseconds', // Fixed to milliseconds only
      clean: results['clean'] as bool,
      verbose: results['verbose'] as bool,
      buildArgs: buildArgs, // Pass the build args
    );

    // Run the deployment
    final deployer = Builder(config);
    final success = await deployer.deploy();

    exit(success ? 0 : 1);
  } catch (e) {
    logger.printError('Error: $e');
    print('');
    _showHelp(parser);
    exit(1);
  }
}

void _showHelp(ArgParser parser) {
  print('Web Cache Killer - Build, cache-bust & deploy Flutter web apps');
  print('');
  print('Usage: web_cache_killer [options]');
  print('');
  print('Options:');
  print(parser.usage);
  print('');
  print('Examples:');
  print('  web_cache_killer                    # Build release version');
  print('  web_cache_killer --wasm             # Build with WebAssembly');
  print('  web_cache_killer --profile          # Build profile version');
  print('  web_cache_killer --debug            # Build debug version');
  print('  web_cache_killer --wasm --profile   # Build profile with WASM');
  print(
    '  web_cache_killer --auto-upload      # Build and upload automatically',
  );
  print('  web_cache_killer --no-zip           # Build only (no zip)');
  print('  web_cache_killer --name release     # Build as release.zip');
  print('  web_cache_killer --verbose          # Show detailed output');
  print('  web_cache_killer --no-clean         # Skip flutter clean step');
  print(
    '  web_cache_killer --build-arg="--tree-shake-icons" # Custom build arg',
  );
  print('');
  print('Build Modes:');
  print('  --release (default)  Optimized for production deployment');
  print('  --profile           For performance analysis with DevTools');
  print('  --debug             For development with debugging support');
  print('  --wasm              Enable WebAssembly compilation');
  print('');
  print('Note: Only one build mode can be used at a time.');
  print('      WASM can be combined with any build mode.');
}

void _showVersion() {
  print('Web Cache Killer v0.0.4');
  print(
    'A CLI tool for building and deploying Flutter web apps with cache busting.',
  );
  print(
    'Now supports WebAssembly, Profile/Debug builds, and custom build arguments!',
  );
}
