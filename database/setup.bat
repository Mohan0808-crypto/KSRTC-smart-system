@echo off
echo ============================================
echo KSRTC Database Setup Script
echo ============================================
echo.

REM Check if MySQL is installed
where mysql >nul 2>nul
if %errorlevel% neq 0 (
    echo ERROR: MySQL is not installed or not in PATH
    echo Please install MySQL and add it to your system PATH
    pause
    exit /b 1
)

echo.
echo Enter MySQL credentials to create database:
set /p mysql_user="MySQL User (default: root): "
if "%mysql_user%"=="" set mysql_user=root

set /p mysql_password="MySQL Password: "

REM Create database
echo.
echo Creating database...
mysql -u %mysql_user% -p%mysql_password% < setup.sql

if %errorlevel% equ 0 (
    echo.
    echo ============================================
    echo SUCCESS: Database created!
    echo ============================================
    echo.
    echo Database name: ksrtc_tracking
    echo Tables created: 19
    echo Views created: 3
    echo Sample data inserted
    echo.
    echo Next steps:
    echo 1. Update backend/config/database.js with your MySQL credentials
    echo 2. Run: npm start (in backend directory)
    echo 3. Run: flutter run (in root directory)
) else (
    echo.
    echo ERROR: Database creation failed!
    echo Check your MySQL credentials and try again.
)

pause
