@echo off
setlocal

cd /d "%~dp0" || exit /b 1

echo.
echo ========================================
echo  Option Wall publish update
echo ========================================
echo.

where git >nul 2>nul
if errorlevel 1 goto NO_GIT

git rev-parse --is-inside-work-tree >nul 2>nul
if errorlevel 1 goto NOT_REPO

set "CURRENT_BRANCH="
for /f %%i in ('git symbolic-ref --quiet HEAD') do set "CURRENT_BRANCH=%%i"
if not "%CURRENT_BRANCH%"=="refs/heads/main" goto WRONG_BRANCH

if not exist daily_data\index.csv goto NO_DATA

echo [INFO] Publishing lightweight public result files only.
echo [INFO] Large raw clean_*.csv and commodity_wall_by_strike_*.csv files stay local.

git rm --cached --ignore-unmatch daily_data\clean_*.csv daily_data\commodity_wall_by_strike_*.csv >nul 2>nul

git add publish_app.py requirements.txt README.md start_publish_dashboard.bat publish_update.bat .gitignore posts
git add daily_data\index.csv
git add daily_data\daily_wall_summary_*.csv
git add daily_data\etf_gamma_by_strike_*.csv
git add daily_data\key_strike_context_*.csv
git add daily_data\wall_confidence_*.csv
git add daily_data\spot_position_features_*.csv
git add daily_data\wall_features_*.csv
git add daily_data\key_level_table_*.csv
git add daily_data\gamma_audit_table_*.csv
git add daily_data\expiry_structure_*.csv
git add daily_data\daily_wall_snapshot_*.csv
git add daily_data\wall_event_log_*.csv
git add daily_data\wall_validation_summary_*.csv
git add daily_data\wall_regime_performance_*.csv
git add daily_data\iv_surface_summary_*.csv
git add daily_data\greek_factor_summary_*.csv
git add daily_data\wall_lifecycle_*.csv
git add daily_data\market_state_table_*.csv
git add daily_data\comparison_table_*.csv
git add daily_data\data_quality_report_*.csv
git add daily_data\etf_quality_by_underlying_*.csv
git add daily_data\spot_price_cleaned_*.csv
git add daily_data\market_structure_report_*.txt
git add daily_data\range_structure_report_*.txt

git diff --cached --quiet
if errorlevel 2 goto COMMIT_FAILED
if not errorlevel 1 goto NO_CHANGES

for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set TS=%%i

git commit -m "update published option wall data %TS%"
if errorlevel 1 goto COMMIT_FAILED

:PUSH
set "LOCAL_SHA="
set "REMOTE_SHA="
git push origin main
if errorlevel 1 goto PUSH_FAILED
for /f %%i in ('git rev-parse refs/heads/main') do set "LOCAL_SHA=%%i"
for /f "tokens=1" %%i in ('git ls-remote --exit-code origin refs/heads/main') do set "REMOTE_SHA=%%i"
if not defined REMOTE_SHA goto VERIFY_FAILED
if /i not "%LOCAL_SHA%"=="%REMOTE_SHA%" goto VERIFY_FAILED

echo.
echo [OK] origin/main verified at %REMOTE_SHA%.
echo Streamlit Cloud should update shortly.
goto END

:WRONG_BRANCH
echo [ERROR] Switch to the main branch before publishing.
goto FAIL

:NO_GIT
echo.
echo [ERROR] Git was not found.
echo Please install Git for Windows first.
goto FAIL

:NOT_REPO
echo.
echo [ERROR] This folder is not a Git repository:
echo D:\codex\options\option_wall_publish
echo.
echo First-time setup is required:
echo   git init
echo   git add .
echo   git commit -m "initial publish app"
echo   git branch -M main
echo   git remote add origin YOUR_GITHUB_REPO_URL
echo   git push -u origin main
goto FAIL

:NO_DATA
echo.
echo [ERROR] daily_data\index.csv was not found.
echo Please run the main dashboard and click Save All first.
goto FAIL

:NO_CHANGES
echo.
echo [INFO] No new commit needed. Checking for pending pushes.
goto PUSH

:COMMIT_FAILED
echo.
echo [ERROR] git commit failed. Please check the message above.
goto FAIL

:PUSH_FAILED
echo.
echo [ERROR] git push failed. Retry this script even if no files change.
goto FAIL

:VERIFY_FAILED
echo [ERROR] Could not verify that origin/main matches the local commit.
goto FAIL

:END
echo.
if /i not "%~1"=="--no-pause" pause
exit /b 0

:FAIL
if /i not "%~1"=="--no-pause" pause
exit /b 1
