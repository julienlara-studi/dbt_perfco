# dbt Setup Instructions

## Problem
The `dbt` command was not recognized because the dbt executable was not in your system PATH.

## Solution
I've created a batch script [`dbt.bat`](dbt.bat:1) in your project directory that wraps the dbt executable with its full path.

## How to Use dbt

### Option 1: Using the batch script (Recommended)
Run dbt commands using the batch script from your project directory:

**In PowerShell:**
```powershell
.\dbt.bat debug
.\dbt.bat run
.\dbt.bat test
.\dbt.bat compile
```

**In Command Prompt (cmd.exe):**
```cmd
dbt.bat debug
dbt.bat run
dbt.bat test
dbt.bat compile
```

### Option 2: Using the full path
Alternatively, you can use the full path to the dbt executable:

**In PowerShell (use the `&` operator):**
```powershell
& "C:\Users\j.lara\AppData\Local\Packages\PythonSoftwareFoundation.Python.3.11_qbz5n2kfra8p0\LocalCache\local-packages\Python311\Scripts\dbt.exe" debug
```

**In Command Prompt (cmd.exe):**
```cmd
"C:\Users\j.lara\AppData\Local\Packages\PythonSoftwareFoundation.Python.3.11_qbz5n2kfra8p0\LocalCache\local-packages\Python311\Scripts\dbt.exe" debug
```

### Option 3: Add to PATH (Permanent solution)
To make `dbt` available from anywhere in your terminal, add the Scripts directory to your system PATH:

1. Open System Properties (Win + R, type `sysdm.cpl`, press Enter)
2. Click on the "Advanced" tab
3. Click "Environment Variables"
4. Under "User variables", find "Path" and click "Edit"
5. Click "New" and add:
   ```
   C:\Users\j.lara\AppData\Local\Packages\PythonSoftwareFoundation.Python.3.11_qbz5n2kfra8p0\LocalCache\local-packages\Python311\Scripts
   ```
6. Click "OK" on all dialogs
7. Restart your terminal

After this, you can use `dbt` directly without the `.bat` extension.

## Current Configuration

Your dbt project is configured as follows:
- **Project name**: perf_co_dbt
- **Profile**: perf_co_dbt
- **Adapter**: BigQuery (dbt-bigquery 1.11.0)
- **dbt-core version**: 1.11.2
- **BigQuery project**: data-edg
- **Dataset**: DataEDG_US
- **Location**: US
- **Authentication method**: OAuth

## dbt debug Results

The `dbt debug` command completed successfully with the following status:

✅ **OK** - profiles.yml file found and valid
✅ **OK** - dbt_project.yml file found and valid
✅ **OK** - BigQuery connection successful
⚠️ **WARNING** - git not found (optional dependency)
✅ **OK** - BigQuery adapter registered

**Important**: Git is not required for basic dbt operations but is needed for some advanced features like installing dbt packages from git repositories. You can ignore this warning if you don't need those features.

## Authentication Configuration

Your dbt project is now configured to use service account authentication with the file [`data-edg-efffbff2ea6d.json`](data-edg-efffbff2ea6d.json:1). This provides a secure way to authenticate with BigQuery without requiring interactive OAuth.

If you need to switch back to OAuth authentication in the future, update your profiles.yml to use `method: oauth` instead of `method: service-account`.

## Next Steps

You can now run dbt commands:

**In PowerShell:**
```powershell
.\dbt.bat debug        # Verify your configuration
.\dbt.bat run          # Execute your models
.\dbt.bat test         # Run tests
.\dbt.bat compile      # Compile SQL without executing
.\dbt.bat docs generate # Generate documentation
```

**In Command Prompt (cmd.exe):**
```cmd
dbt.bat debug        # Verify your configuration
dbt.bat run          # Execute your models
dbt.bat test         # Run tests
dbt.bat compile      # Compile SQL without executing
dbt.bat docs generate # Generate documentation
```
