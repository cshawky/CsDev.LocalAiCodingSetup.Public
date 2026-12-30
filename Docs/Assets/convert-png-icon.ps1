Add-Type -AssemblyName System.Drawing
$png = [System.Drawing.Bitmap]::FromFile("C:\Dev\_Config\docs\Assets\icons8-colibri-60.png")
$icon = [System.Drawing.Icon]::FromHandle($png.GetHicon())
$fs = [System.IO.File]::Create("C:\Dev\_Config\docs\Assets\icons8-colibri-60.ico")
$icon.Save($fs)
$fs.Close()