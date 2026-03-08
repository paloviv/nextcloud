<?php
/**
 * Nextcloud Configuration Tuning
 * 
 * This file contains recommended configuration tuning for your Nextcloud installation
 * when running in Docker. These settings should be merged with your existing config.php
 * 
 * Location: /mnt/sda1/nextcloud/app/config/config.php
 */

// ============================================================================
// TRUSTED DOMAINS
// ============================================================================
// Add both local IP and external domain to trusted domains
'trusted_domains' => array(
    0 => '192.168.1.65:8080',      // Local IP address
    1 => 'nextcloud.palovi.org',   // External domain
),

// ============================================================================
// SSL/HTTPS CONFIGURATION
// ============================================================================
// Force HTTPS protocol (important when behind proxy/tunnel)
'overwriteprotocol' => 'https',

// ============================================================================
// REGION AND LOCALIZATION
// ============================================================================
// Set default phone region
'default_phone_region' => 'US',

// ============================================================================
// FEATURES
// ============================================================================
// Enable preview generation (requires imagick)
'enable_previews' => true,
'preview_max_x' => 2048,
'preview_max_y' => 2048,
'preview_max_memory' => 512,  // in MB

// ============================================================================
// PERFORMANCE SETTINGS
// ============================================================================
// APCu cache for local caching (faster than Redis for single-instance)
'memcache.local' => '\\OC\\Memcache\\APCu',

// ============================================================================
// SECURITY SETTINGS
// ============================================================================
// Set to false if you want to enable maintenance mode
'maintenance' => false,

// Increase the token lifetime
'remember_login_cookie_lifetime' => 60 * 60 * 24 * 15,  // 15 days

// ============================================================================
// DATABASE SETTINGS
// ============================================================================
// Database connection pooling
'dbtableprefix' => 'oc_',

// ============================================================================
// LOGGING
// ============================================================================
// Set log level (0=debug, 1=info, 2=warning, 3=error, 4=fatal)
'loglevel' => 2,
'logfile' => '/var/www/html/data/nextcloud.log',

// ============================================================================
// THEMING
// ============================================================================
// Custom theme directory
'theme' => '',  // Set to your theme name if custom theme installed

// ============================================================================
// UPLOAD LIMITS (also set in PHP config)
// ============================================================================
// These match the PHP settings in nextcloud-php.ini
'upload_max_filesize' => '1G',
'post_max_size' => '1G',
