# tools

Both scripts run in Windows PowerShell 5.1 (built into Windows 10/11), no installation needed.

| Script | Purpose |
|---|---|
| `baudscan.ps1` | Captures the boot log at several baud rates and shows which one is readable. Saves `radio_<baud>.bin` to the desktop. |
| `logo_resize.ps1` | Crops all JPGs on the USB stick to 1024x600 and puts them into the `logo` folder for the boot-logo menu. |

Run with:

```
powershell -ExecutionPolicy Bypass -File baudscan.ps1 -Port COM6
powershell -ExecutionPolicy Bypass -File logo_resize.ps1 -Drive L:\
```

Adjust `COM6` (Device Manager -> Ports) and `L:\` (drive letter of the USB stick).
