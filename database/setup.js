#!/usr/bin/env node

/**
 * Database Setup Script for KSRTC Bus Tracking System
 * Run with: node setup.js
 */

const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
const readline = require('readline');

const rl = readline.createInterface({
  input: process.stdin,
  output: process.stdout
});

function question(prompt) {
  return new Promise(resolve => {
    rl.question(prompt, resolve);
  });
}

async function setupDatabase() {
  try {
    console.log('\n============================================');
    console.log('KSRTC Database Setup');
    console.log('============================================\n');

    // Get MySQL credentials
    const host = await question('MySQL Host (default: localhost): ') || 'localhost';
    const user = await question('MySQL User (default: root): ') || 'root';
    const password = await question('MySQL Password: ');
    const port = parseInt(await question('MySQL Port (default: 3306): ') || '3306');

    console.log('\n⏳ Connecting to MySQL...');

    // Connect to MySQL
    const connection = await mysql.createConnection({
      host,
      user,
      password,
      port,
      multipleStatements: true
    });

    console.log('✅ Connected to MySQL\n');

    // Read SQL file
    console.log('📖 Reading setup.sql...');
    const sqlFilePath = path.join(__dirname, 'setup.sql');
    const sql = fs.readFileSync(sqlFilePath, 'utf8');

    console.log('🔧 Executing database setup...\n');

    // Execute SQL statements
    await connection.query(sql);

    console.log('\n✅ Database setup completed successfully!\n');
    console.log('============================================');
    console.log('Summary:');
    console.log('============================================');
    console.log('✓ Database: ksrtc_tracking');
    console.log('✓ Tables: 19 created');
    console.log('✓ Views: 3 created');
    console.log('✓ Sample data: Inserted');
    console.log('✓ Indexes: Optimized\n');

    console.log('Next steps:');
    console.log('1. Update backend/config/database.js with credentials');
    console.log('2. npm start (in backend directory)');
    console.log('3. flutter run (in root directory)\n');

    await connection.end();
    rl.close();

  } catch (error) {
    console.error('❌ ERROR:', error.message);
    console.error('\nPlease check:');
    console.error('- MySQL is running');
    console.error('- Credentials are correct');
    console.error('- setup.sql file exists');
    rl.close();
    process.exit(1);
  }
}

// Run setup
setupDatabase();
